"""Step 3. Validate PostgreSQL and Debezium JDBC without activating replication."""

import json
import re
import subprocess
import sys
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

from common import connect, require, run
from verify_t01 import TABLES, VERSIONS

KEYS = {name: pk for name, (_, pk) in TABLES.items()} | {"latency_probe": "id"}
VIEWS = {"v_integrity_violations", "v_p3_contract_facts", "v_q6_bitemporal_point"}
PLUGIN = "io.debezium.connector.jdbc.JdbcSinkConnector"
TIMESTAMP = "timestamp(6) without time zone"
TYPES = {
    "bigint(20) unsigned": "numeric(20,0)", "tinyint(3) unsigned": "smallint",
    "int(11)": "integer", "tinyint(1)": "smallint", "datetime(6)": TIMESTAMP,
    "date": "date", "decimal(12,2)": "numeric(12,2)", "decimal(14,2)": "numeric(14,2)",
    "char(2)": "character(2)", "text": "text",
    **{f"varchar({n})": f"character varying({n})" for n in (9, 32, 120, 128)},
}


def mariadb(sql):
    return run(["docker", "compose", "exec", "-T", "mariadb", "sh", "-ec",
                'export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"; '
                'exec mariadb --protocol=socket -uroot --default-character-set=utf8mb4 '
                '--batch --skip-column-names --raw two_clocks'], sql)


def postgres(config, sql):
    password = config["connection.password"]
    require(password and not any(ch in password for ch in "\r\n"), "parolă JDBC invalidă")
    return run(["docker", "compose", "exec", "-T", "postgres", "sh", "-ec",
                'IFS= read -r PGPASSWORD; export PGPASSWORD; '
                'exec psql -X -qAt -F "$1" -v ON_ERROR_STOP=1 -h postgres -p 5432 -U "$2" -d target',
                "psql", "\t", config["connection.username"]], password + "\n" + sql)


def expected_columns():
    # The catalog describes even the empty tc_write_context table.
    sql = """
        SELECT c.table_name, c.column_name, c.column_type, c.is_nullable
        FROM information_schema.columns c
        JOIN information_schema.tables t USING(table_schema,table_name)
        WHERE c.table_schema=DATABASE() AND t.table_type='BASE TABLE'
        ORDER BY c.table_name, c.ordinal_position;
    """
    columns = defaultdict(list)
    for line in mariadb(sql).splitlines():
        table, name, kind, nullable = line.split("\t")
        require(kind in TYPES, f"tip netradus la {table}.{name}: {kind}")
        columns[table].append((name, TYPES[kind], nullable))
    require(columns.keys() == TABLES.keys(), "inventarul A1 a fost modificat")
    columns["latency_probe"] = [("id", "integer", "NO"), ("sent", TIMESTAMP, "NO"),
                                ("arrived", TIMESTAMP, "NO")]
    return columns


def check_postgres(config):
    sql = Path("scripts/checks/target.sql").read_text(encoding="utf-8")
    sql += "\n" + "\nUNION ALL\n".join(
        f"SELECT 'rows', '{table}', COUNT(*) FROM public.{table}" for table in KEYS
    ) + ";\nCOMMIT;"
    data = defaultdict(list)
    for line in postgres(config, sql).splitlines():
        tag, *fields = line.split("\t")
        data[tag].append(tuple(fields))

    (version, db, schema, user, zone, encoding, admin, create), = data["server"]
    print(f"PostgreSQL {version} | {db}.{schema} | {user} | {zone} | {encoding}")
    require(version.startswith("17.") and (db, schema, user, zone, encoding, admin, create) ==
            ("target", "public", "tc_sink", "UTC", "UTF8", "f", "t"), "server sau rol incorect")
    keys = {table: pk for table, owner, pk in data["table"]}
    require(keys == KEYS, f"inventar sau chei primare incorecte: {keys}")
    require(all(owner == user for _, owner, _ in data["table"]), "proprietarul tabelelor")
    expected = expected_columns()
    observed = defaultdict(list)
    defaults = {}
    for table, name, kind, nullable, default in data["column"]:
        observed[table].append((name, kind, nullable))
        if default != "-":
            defaults[table, name] = default
    rows = dict(data["rows"])
    print(f"{'Tabel':28} {'Cheie primară':24} {'Coloane':>8} {'Rânduri':>8}")
    for table, pk in KEYS.items():
        print(f"{table:28} {pk:24} {len(observed[table]):8} {rows[table]:>8}")
        require(rows[table] == '0', f"{table} conține deja date, verificarea precedă snapshotul")
        require(observed[table] == expected[table], f"nume, ordine, tip sau NULL în {table}")
    wanted = {("tc_write_context", "armed"): "0", ("tc_write_context", "operations"): "0",
              ("latency_probe", "arrived"): "(clock_timestamp() AT TIME ZONE 'UTC'::text)"}
    for table in VERSIONS:
        wanted[table, "valid_to"] = "'9999-12-31'::date"
        wanted[table, "tx_to"] = "'9999-12-31 23:59:59.999999'::timestamp without time zone"
    require(defaults == wanted, f"valori implicite incorecte: {defaults}")
    require(data["objects"] == [("0", "6", "38", "8", "0", "0", "0")],
            f"FK/UNIQUE/CHECK/indexuri/secvențe/triggere/coloane generate: {data['objects']}")
    require({v for v, in data["view"]} == VIEWS and data["queries"] == [("0", "0", "0")],
            "vederi lipsă sau nepopulate corect")
    print(f"{len(data['column']) - 3} coloane A1 comparate cu MariaDB + 3 pentru sondă")
    print("14 tabele goale | 14 PK | 6 UNIQUE | 38 CHECK | 8 indexuri secundare")
    print("0 FK | 0 secvențe | 0 triggere | 0 coloane generate | 3 vederi goale")
    print("TCP tc_sink | proprietar fără superuser | CREATE în public | valori implicite verificate")


def check_settings(config):
    source = json.loads(Path("connectors/source.json").read_text(encoding="utf-8"))["config"]
    prefix = source["topic.prefix"] + "." + source["database.include.list"] + "."
    pattern = r"^a1\.two_clocks\.([^.]+)$"
    expected = {
        "connector.class": PLUGIN, "tasks.max": "1", "connection.username": "tc_sink",
        "connection.url": "jdbc:postgresql://postgres:5432/target", "use.time.zone": "UTC",
        "insert.mode": "upsert", "primary.key.mode": "record_key", "delete.enabled": "true",
        "schema.evolution": "basic", "quote.identifiers": "false", "topics.regex": pattern,
        "transforms": "route", "transforms.route.regex": pattern, "transforms.route.replacement": "$1",
        "transforms.route.type": "org.apache.kafka.connect.transforms.RegexRouter",
        "consumer.override.auto.offset.reset": "earliest",
    }
    for key, value in expected.items():
        require(config.get(key) == value, f"valoare incorectă la {key}")
    require("primary.key.fields" not in config and "topics" not in config,
            "folosim cheia integrală a fiecărui mesaj și filtrul topics.regex")
    include = re.compile(config["topics.regex"])
    for table in KEYS:
        topic = prefix + table
        match = include.fullmatch(topic)
        require(match and match[1] == table, f"rutare incorectă pentru {topic}")
    for topic in (source["topic.prefix"], source["schema.history.internal.kafka.topic"],
                  "a1_connect_configs", "a1.university.player", prefix, prefix + "club.extra"):
        require(not include.fullmatch(topic), f"topic inclus din greșeală: {topic}")
    print(f"Rutare verificată local | {prefix}<tabel> → <tabel> | 14 nume acceptate, 6 respinse")


def validate_sink(name, config):
    plugins = [p for p in connect("connector-plugins") if p["class"] == PLUGIN and p["type"] == "sink"]
    require(plugins, "lipsește pluginul Debezium JDBC")
    print(f"{PLUGIN} {plugins[0]['version']}")
    # Source-file mode uses the JDK bundled with Connect. Only stdin carries credentials.
    probe = Path("scripts/checks/JdbcProbe.java").read_text(encoding="utf-8")
    client = """
        file=$(mktemp --suffix=.java)
        trap 'rm -f -- "$file"' EXIT
        printf '%s' "$1" > "$file"
        set -- /kafka/connect/debezium-connector-jdbc/postgresql-*.jar
        test -r "$1"
        java -cp "$1" "$file"
    """
    credentials = "".join(config["connection." + key] + "\n" for key in ("url", "username", "password"))
    print(run(["docker", "compose", "exec", "-T", "connect", "sh", "-ec", client, "probe", probe],
              credentials).strip())
    path = f"connector-plugins/{PLUGIN}/config/validate"
    result = connect(path, {**config, "name": name})
    errors = [item["definition"]["name"] for item in result["configs"] if item["value"]["errors"]]
    unknown = config.keys() - {item["definition"]["name"] for item in result["configs"]}
    print(f"PUT /{path} | error_count = {result['error_count']}")
    require(result["name"] == PLUGIN and result["error_count"] == 0 and not errors and not unknown,
            f"proprietăți cu erori {errors}, necunoscute {sorted(unknown)}")


def main():
    sink = json.loads(Path("connectors/sink.json").read_text(encoding="utf-8"))
    require(sink["name"] == "sink-postgres-target", "numele conectorului JDBC")
    print("Two Clocks |", sink["name"], "|", datetime.now(timezone.utc).isoformat(timespec="seconds"))
    check_settings(sink["config"])
    require(connect("connectors") == [], "pasul 3 se verifică înainte de înregistrare")
    check_postgres(sink["config"])
    validate_sink(sink["name"], sink["config"])
    require(connect("connectors") == [], "lista conectorilor s-a schimbat")
    print("PASS TARGET | schema goală, JDBC validat, zero conectori înregistrați")


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, ValueError, IndexError, subprocess.TimeoutExpired) as exc:
        sys.exit(f"FAIL TARGET: {exc}")
