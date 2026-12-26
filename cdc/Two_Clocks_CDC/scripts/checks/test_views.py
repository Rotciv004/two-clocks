"""Test the translated SQL in a disposable Compose project. No Kafka or replay."""

from collections import defaultdict
from decimal import Decimal
import json
from pathlib import Path
import re

from common import require, run
from verify_target import expected_columns, mariadb, postgres
from verify_t01 import TABLES

Q6 = """fact_kind, club_code, subject_code, subject_name, agreement_kind, salary_eur,
        version_id, valid_from, valid_to, tx_from, tx_to, tx_id"""


def copy_field(value):
    if value is None:
        return r"\N"
    return (str(value).replace("\\", "\\\\").replace("\t", "\\t")
            .replace("\n", "\\n").replace("\r", "\\r"))


def read_t01():
    columns = expected_columns()
    sql = ["START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY;"]
    for table in TABLES:
        names = ",".join(f"`{name}`" for name, _, _ in columns[table])
        sql.append(f"SELECT '{table}', JSON_ARRAY({names}) FROM `{table}`;")
    sql.extend(["SELECT 'Q0', COUNT(*) FROM v_integrity_violations;",
                f"SELECT 'Q6', JSON_ARRAY({Q6}) FROM v_q6_bitemporal_point "
                "ORDER BY fact_kind, subject_code, version_id;", "COMMIT;"])
    data = defaultdict(list)
    for line in mariadb("\n".join(sql)).splitlines():
        table, row = line.split("\t")
        data[table].append(json.loads(row, parse_float=Decimal))
    require(data["Q0"] == [0] and len(data["Q6"]) == 13, "sursa de test nu este la T01")
    return data


def main():
    project = json.loads(run(["docker", "compose", "config", "--format", "json"]))["name"]
    require(re.fullmatch(r"two-clocks-cdc-test-03-[a-z0-9-]+", project),
            "testul se execută numai în proiectul separat indicat în docs/pasul-3.md")
    print("Test SQL izolat |", project)
    config = json.loads(Path("connectors/sink.json").read_text(encoding="utf-8"))["config"]
    data = read_t01()
    sql = ["BEGIN;"]
    for table, (count, _) in TABLES.items():
        require(len(data[table]) == count, f"număr de rânduri T01 incorect pentru {table}")
        sql.append(f"COPY public.{table} FROM STDIN;")
        sql.extend("\t".join(map(copy_field, row)) for row in data[table])
        sql.append(r"\.")
    times = ", ".join(f"to_char({t}, 'YYYY-MM-DD HH24:MI:SS.US')" for t in ("tx_from", "tx_to"))
    fields = Q6.replace("tx_from, tx_to", times)
    sql.append(f"SELECT 'Q6', json_build_array({fields}) FROM v_q6_bitemporal_point "
               "ORDER BY fact_kind, subject_code, version_id;")
    sql.append(Path("scripts/checks/test_views.sql").read_text(encoding="utf-8"))
    results = postgres(config, "\n".join(sql)).splitlines()
    q6, tests = [], []
    for line in results:
        label, value = line.split("\t")
        if label == "Q6":
            q6.append(json.loads(value, parse_float=Decimal))
        else:
            require(value == "t", label)
            tests.append(label)
    require(q6 == data["Q6"], "Q6 diferă între MariaDB și PostgreSQL")
    require(len(tests) == 14, "teste SQL incomplete")
    print("COPY în tranzacție | 218 rânduri T01 | 13 tabele | fără conectori")
    print("PASS Q6 | 13 rânduri × 12 coloane identice, inclusiv sume, NULL și TT la 6 zecimale")
    for test in tests:
        print("PASS", test)
    print("ROLLBACK | verificare locală a SQL-ului, fără redarea T02–T38")


if __name__ == "__main__":
    main()
