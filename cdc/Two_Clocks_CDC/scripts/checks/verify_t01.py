"""Read the actual MariaDB container in one consistent, read-only transaction."""

from collections import defaultdict
from datetime import datetime, timezone
import subprocess
import sys


# Expected row count and ordered primary key, from A1 (01_schema and 02_data).
TABLES = {
    "player": (60, "player_id"),
    "coach": (8, "coach_id"),
    "club": (6, "club_id"),
    "season": (2, "season_id"),
    "contract": (60, "contract_id"),
    "head_coach_role": (6, "role_id"),
    "tx_registry": (1, "tx_id"),
    "tx_event_tag": (1, "tx_id,event_code"),
    "query_params": (1, "params_id"),
    "club_version": (6, "version_id"),
    "contract_version": (60, "version_id"),
    "head_coach_role_version": (7, "version_id"),
    "tc_write_context": (0, "connection_id"),
}
VERSIONS = [name for name in TABLES if name.endswith("_version")]
TT = {"tx_registry.tx_time", "query_params.known_at", "tc_write_context.tx_time"}
TT.update(f"{name}.{col}" for name in VERSIONS for col in ("tx_from", "tx_to"))


def read_source():
    # Identifiers come only from the fixed A1 inventory. Avoid estimated TABLE_ROWS.
    counts = "\nUNION ALL\n".join(
        f"SELECT 'count', '{name}', COUNT(*) FROM `{name}`" for name in TABLES
    )
    versions = "\nUNION ALL\n".join(
        f"SELECT tx_id, tx_from, tx_to FROM `{name}`" for name in VERSIONS
    )
    sql = f"""
    START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY;
    SELECT 'server', VERSION(), DATABASE(), @@time_zone, @@collation_connection;
    SELECT 'pk', t.table_name, COALESCE(GROUP_CONCAT(k.column_name ORDER BY
           k.ordinal_position SEPARATOR ','), '-')
    FROM information_schema.tables t
    LEFT JOIN information_schema.key_column_usage k
      ON k.table_schema=t.table_schema AND k.table_name=t.table_name
      AND k.constraint_name='PRIMARY'
    WHERE t.table_schema=DATABASE() AND t.table_type='BASE TABLE'
    GROUP BY t.table_name;
    {counts};
    SELECT 'tt', CONCAT(c.table_name, '.', c.column_name), c.column_type
    FROM information_schema.columns c
    JOIN information_schema.tables t USING(table_schema,table_name)
    WHERE c.table_schema=DATABASE() AND t.table_type='BASE TABLE'
      AND c.column_name IN ('tx_from','tx_to','tx_time','known_at')
    ORDER BY c.table_name,c.column_name;
    SELECT 'objects',
      (SELECT COUNT(*) FROM information_schema.referential_constraints
       WHERE constraint_schema=DATABASE()),
      (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()),
      (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema=DATABASE()),
      (SELECT COUNT(*) FROM information_schema.views WHERE table_schema=DATABASE());
    SELECT 'event', LEFT(r.reason,3), t.event_code, r.tx_time
    FROM tx_registry r JOIN tx_event_tag t USING(tx_id);
    SELECT 'open', COUNT(*) FROM ({versions}) v JOIN tx_registry r USING(tx_id)
    WHERE v.tx_from=r.tx_time AND v.tx_to='9999-12-31 23:59:59.999999';
    SELECT 'Q0', COUNT(*) FROM v_integrity_violations;
    SELECT 'Q6', club_code, subject_code, subject_name FROM v_q6_bitemporal_point
    WHERE fact_kind='HEAD_COACH';
    SELECT 'contracts', COUNT(DISTINCT subject_code) FROM v_q6_bitemporal_point
    WHERE fact_kind='CONTRACT' AND club_code='CL01';
    SELECT 'unicode', club_name FROM club_version JOIN club USING(club_id)
    WHERE club_code='CL01';
    COMMIT;
    """
    cmd = [
        "docker", "compose", "exec", "-T", "mariadb", "sh", "-ec",
        'export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"; '
        'exec mariadb --protocol=socket -uroot --default-character-set=utf8mb4 '
        '--batch --skip-column-names --raw two_clocks',
    ]
    result = subprocess.run(cmd, input=sql, stdout=subprocess.PIPE,
                            encoding="utf-8", check=True, timeout=60)
    data = defaultdict(list)
    for line in result.stdout.splitlines():
        tag, *fields = line.split("\t")
        data[tag].append(tuple(fields))
    return data


def verify(data):
    errors = []

    def check(label, actual, expected):
        if actual != expected:
            errors.append(f"{label}: observat {actual!r}, așteptat {expected!r}")

    print("Two Clocks | T01 |", datetime.now(timezone.utc).isoformat(timespec="seconds"))
    (version, db, zone, collation), = data["server"]
    print(version, db, zone, collation)
    check("bază, fus orar și colationare", (db, zone, collation),
          ("two_clocks", "+00:00", "utf8mb4_unicode_ci"))
    check("MariaDB", version.split("-")[0], "11.8.8")
    keys = dict(data["pk"])
    counts = {name: int(n) for name, n in data["count"]}
    check("inventar", sorted(keys), sorted(TABLES))
    print(f"\n{'Tabel':28} {'Cheie primară':24} {'Rânduri':>8} {'Așteptat':>9}")
    for name, (expected, pk) in TABLES.items():
        key, actual = keys.get(name, "-"), counts.get(name, -1)
        print(f"{name:28} {key:24} {actual:8} {expected:9}")
        check(name, (actual, key), (expected, pk))
    total = sum(counts.values())
    versions = sum(counts.get(table, 0) for table in VERSIONS)
    print(f"\n{len(keys)} tabele | {total} rânduri | {versions} versiuni")
    check("total", (total, versions), (218, 73))
    print("\nColoane TT")
    for field, column_type in data["tt"]:
        print(f"{field:38} {column_type}")
    check("TT", dict(data["tt"]), {field: "datetime(6)" for field in TT})

    expected = {
        "objects": ("11", "17", "13", "16"),  # FK, triggers, routines, views
        "event": ("T01", "E1", "2025-07-01 09:00:00.000000"),
        "open": ("73",),
        "Q0": ("0",),
        "Q6": ("CL01", "H01", "Andrei Ionescu"),
        "contracts": ("12",),
        "unicode": ("FC Someș",),
    }
    print("\nobjects = FK / triggere / rutine / vederi")
    for tag, row in expected.items():
        print(f"{tag:12}", " | ".join(" ".join(record) for record in data[tag]))
        check(tag, data[tag], [row])
    if errors:
        raise SystemExit("FAIL T01\n" + "\n".join(errors))
    print("\nPASS T01")


if __name__ == "__main__":
    try:
        verify(read_source())
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
        sys.exit(f"Verificarea MariaDB a eșuat. {exc}")
