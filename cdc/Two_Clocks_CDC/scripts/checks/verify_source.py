"""Step 2. Check the MariaDB source and validate its config without registering it."""

import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

from common import connect, require, run
from verify_t01 import TABLES

PLUGIN = "io.debezium.connector.mariadb.MariaDbConnector"
# These four options are not listed individually by Connect 4.3's validation API.
KAFKA_SETTINGS = {
    "schema.history.internal.kafka.bootstrap.servers": "kafka:9092",
    "schema.history.internal.kafka.topic": "history.two_clocks",
    "topic.creation.default.replication.factor": "1",
    "topic.creation.default.partitions": "1",
}
SOURCE_SETTINGS = {
    "connector.class": PLUGIN, "tasks.max": "1",
    "database.hostname": "mariadb", "database.port": "3306",
    "database.user": "debezium", "database.include.list": "two_clocks",
    "snapshot.mode": "initial", "topic.prefix": "a1",
    "include.schema.changes": "true",
    "time.precision.mode": "adaptive_time_microseconds",
    "decimal.handling.mode": "precise", "bigint.unsigned.handling.mode": "precise",
}


def validate_settings(config):
    for key, expected in {**SOURCE_SETTINGS, **KAFKA_SETTINGS}.items():
        require(config.get(key) == expected, f"{key} trebuie să fie {expected}")
    require(isinstance(config.get("database.password"), str) and config["database.password"],
            "lipsește parola contului de laborator")
    require("table.include.list" not in config and "table.exclude.list" not in config,
            "filtrul trebuie să permită și viitorul tabel latency_probe")
    require("driver.allowPublicKeyRetrieval" not in config, "opțiune rămasă din demo-ul MySQL")


def check_mariadb(config):
    # The static A1 inventory also proves SELECT on tables with zero rows.
    sql = Path("scripts/checks/cdc.sql").read_text(encoding="utf-8")
    sql += "\nSTART TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY;\n"
    sql += "\nUNION ALL\n".join(
        f"SELECT 'rows', '{table}', COUNT(*) FROM `{table}`" for table in TABLES
    )
    sql += ";\nCOMMIT;"
    cmd = [
        "docker", "compose", "exec", "-T", "mariadb",
        "mariadb", "--defaults-file=/dev/stdin", "--protocol=tcp", "--batch",
        "--skip-column-names", "--raw", "-h", config["database.hostname"],
        "-P", config["database.port"], "-u", config["database.user"],
        config["database.include.list"], "-e", sql,
    ]
    password = config["database.password"]
    require(not any(ch in password for ch in "\r\n"), "parolă invalidă")
    client = "[client]\npassword=" + json.dumps(password, ensure_ascii=False) + "\n"
    lines = run(cmd, client).splitlines()
    account, version, db, gtid = lines[0].split("\t")
    require((account, db) == ("debezium@%", "two_clocks"), "cont sau bază incorectă")
    require(gtid, "gtid_binlog_pos este gol")
    filename, position, *_ = lines[1].split("\t")
    require(filename.startswith("mariadb-bin.") and int(position) >= 4, "poziție binlog invalidă")
    print(f"MariaDB {version} | {account} | {db}")
    print(f"GTID {gtid} | SHOW MASTER STATUS {filename} / {position}")
    settings, grants, counts = {}, [], {}
    for line in lines[2:]:
        if line.startswith("GRANT "):
            grants.append(line.partition(" IDENTIFIED ")[0])
        elif line.startswith("rows\t"):
            _, table, count = line.split("\t")
            counts[table] = int(count)
        else:
            key, value = line.split("\t")
            settings[key] = value
    for key, value in settings.items():
        print(f"  {key} = {value or '(gol)'}")
    for key, value in {
        "log_bin": "ON", "binlog_format": "ROW", "binlog_row_image": "FULL",
        "binlog_legacy_event_pos": "ON", "log_bin_compress": "OFF",
        "gtid_strict_mode": "ON", "time_zone": "+00:00",
        "binlog_expire_logs_seconds": "259200", "binlog_do_db": "", "binlog_ignore_db": "",
    }.items():
        require(settings.get(key) == value, f"setarea MariaDB {key}")
    source_id = int(settings["server_id"])
    replica_id = int(config["database.server.id"])
    require(source_id > 0 and 1 <= replica_id < 2**32 and replica_id != source_id,
            "identificatorii de replicare trebuie să fie pozitivi și diferiți")
    print(f"  database.server.id = {replica_id}")
    print("SHOW GRANTS (fără date de autentificare)")
    for grant in grants:
        print("  " + grant)
    privileges = {priv.strip() for grant in grants if " ON *.* TO " in grant
                  for priv in grant[6:].split(" ON ")[0].split(",")}
    needed = {"RELOAD", "SHOW DATABASES", "REPLICATION SLAVE", "BINLOG MONITOR"}
    require(needed <= privileges, f"lipsesc drepturi globale {sorted(needed - privileges)}")
    require(counts == {name: row[0] for name, row in TABLES.items()}, "SELECT sau volume T01")
    print(f"SELECT confirmat pe {len(counts)} tabele, {sum(counts.values())} rânduri la T01")


def check_connect(name, config):
    plugins = [p for p in connect("connector-plugins") if p["class"] == PLUGIN and p["type"] == "source"]
    require(plugins, f"lipsește pluginul {PLUGIN}")
    print(f"Kafka Connect {connect('')['version']} | {PLUGIN} {plugins[0]['version']}")
    before = connect("connectors")
    print("Conectori înainte:", before)
    require(before == [], "pasul 2 se verifică înainte de înregistrarea de la pasul 4")
    path = f"connector-plugins/{PLUGIN}/config/validate"
    print("PUT /" + path)
    result = connect(path, {**config, "name": name})
    fields = {item["definition"]["name"] for item in result["configs"]}
    errors = [item["definition"]["name"] for item in result["configs"] if item["value"]["errors"]]
    print(f"error_count = {result['error_count']}")
    require(result["name"] == PLUGIN and result["error_count"] == 0 and not errors,
            f"probleme de validare la {errors}")
    unknown = config.keys() - fields - KAFKA_SETTINGS.keys()
    require(not unknown, f"opțiuni nerecunoscute: {sorted(unknown)}")
    print("Proprietăți Kafka verificate local:")
    for key in KAFKA_SETTINGS:
        print(f"  {key} = {config[key]}")
    after = connect("connectors")
    print("Conectori după:", after)
    require(after == before, "lista conectorilor s-a schimbat")
    topics = run(["bash", "scripts/topics.sh"]).splitlines()
    print("Topicuri existente:", ", ".join(sorted(topics)))
    require({"a1_connect_configs", "a1_connect_offsets", "a1_connect_statuses"} <= set(topics),
            "lipsesc topicuri interne Kafka Connect")
    require(not any(t == "a1" or t.startswith("a1.two_clocks.") or
                    t == config["schema.history.internal.kafka.topic"] for t in topics),
            "există deja topicuri ale sursei")


def main():
    source = json.loads(Path("connectors/source.json").read_text(encoding="utf-8"))
    require(source["name"] == "src-mariadb-two-clocks", "numele conectorului")
    config = source["config"]
    print("Two Clocks |", source["name"], "|", datetime.now(timezone.utc).isoformat(timespec="seconds"))
    validate_settings(config)
    check_mariadb(config)
    check_connect(source["name"], config)
    print("PASS CDC | configurație validată fără înregistrare")


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, ValueError, IndexError, subprocess.TimeoutExpired) as exc:
        sys.exit(f"FAIL CDC: {exc}")
