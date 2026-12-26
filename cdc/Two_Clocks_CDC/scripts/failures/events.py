"""Read the incident topics with no commits, including when PostgreSQL is down."""

import sys
from collections import Counter
from datetime import datetime, timedelta
from time import monotonic, sleep

from checks.replica import require
from checks.stream import messages
from checks.temporal import numeric_id


def deleted(old, test):
    found = set()
    deleted_at = None
    for offset, key, value in messages("contract_version", include_tombstones=True):
        version = numeric_id(key["payload"]["version_id"])
        if version not in (old, test):
            continue
        if value is None:
            require(version == test and deleted_at is not None and offset > deleted_at,
                    "Tombstone fără ștergerea anterioară a versiunii de probă")
            print(f"contract_version | offset={offset} | version_id={version} | tombstone (value=NULL)")
            found.add((version, "tombstone"))
            continue
        p = value["payload"]
        op = p["op"]
        before, after = p["before"], p["after"]
        print(f"contract_version | offset={offset} | version_id={version} | op={op}")
        if op == "u" and version == old:
            end = datetime(1970, 1, 1) + timedelta(microseconds=after["tx_to"])
            require(end == datetime(2026, 4, 25, 10) and before["tx_to"] > after["tx_to"],
                    "T25 nu închide TT")
            print(f"T25 | tx_to={end} | cheia rămâne prezentă")
        if op == "d":
            require(version == test and after is None and numeric_id(before["version_id"]) == test,
                    "Ștergere neașteptată")
            deleted_at = offset
        found.add((version, op))
    require(found == {(old, "c"), (old, "u"), (test, "c"), (test, "d"), (test, "tombstone")},
            f"Istoric Kafka neașteptat: {found}")


def markers(case, expected):
    end = monotonic() + 30
    while True:
        hits = {}
        for offset, key, value in messages("tx_registry"):
            p = value["payload"]
            row = p["after"]
            if row and row["reason"].startswith(f"CDC5.{case}."):
                require(p["op"] == "c" and key["payload"]["tx_id"] == row["tx_id"], "Cheie diferită")
                hits[offset] = (numeric_id(row["tx_id"]), row["reason"])
        expected_marks = {f"CDC5.{case}.{i:02}" for i in range(1, expected+1)}
        if {reason for _, reason in hits.values()} == expected_marks:
            break
        require(monotonic() < end, f"Lipsesc tranzacții din Kafka: {hits}")
        sleep(1)
    for offset, (tx_id, marker) in hits.items():
        print(f"tx_registry | offset={offset} | tx_id={tx_id} | {marker} | op=c")
    counts = Counter(k for k, _ in hits.values())
    require(len(counts) == expected, "Număr incorect de chei distincte")
    print(f"Kafka | {len(counts)} chei distincte | {len(hits)} inserări")


if __name__ == "__main__":
    action, a, b = sys.argv[1:]
    {"delete": deleted, "markers": markers}[action](int(a), int(b))
