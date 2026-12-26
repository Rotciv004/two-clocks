"""Step 4 acceptance tests for the two independent time axes in Two Clocks."""

import base64
import json
import sys
from collections import Counter
from datetime import datetime, timedelta
from decimal import Decimal

from .replica import TABLES, digest, normalized, query, require
from .stream import messages


def q0(my, pg):
    violations = []
    for name, db in (("MariaDB", my), ("PostgreSQL", pg)):
        rows = query(db, "SELECT * FROM v_integrity_violations")
        print(f"Q0 | {name} | {len(rows)} încălcări")
        violations.extend((name, row) for row in rows)
    require(not violations, f"Încălcări Q0: {violations[:5]}")
    print("PASS Q0 | I1, I2, I3")


def orphans(my, pg):
    links = query(my, """
        SELECT table_name, column_name, referenced_table_name, referenced_column_name
        FROM information_schema.key_column_usage
        WHERE table_schema=DATABASE() AND referenced_table_name IS NOT NULL
        ORDER BY table_name, column_name""")
    require(len(links) == len(set(links)) == 11, f"Inventar FK neașteptat: {links}")
    print(f"{'Copil':39} {'Părinte':29} MariaDB PostgreSQL")
    failures = []
    for child, field, parent, key in links:
        require(child in TABLES and parent in TABLES and field == key == TABLES[parent][1],
                f"Relație necunoscută: {child}.{field} → {parent}.{key}")
        pk = ", ".join("c." + name for name in TABLES[child][1].split(","))
        sql = f"""SELECT {pk} FROM {child} c LEFT JOIN {parent} p ON c.{field}=p.{key}
                  WHERE c.{field} IS NOT NULL AND p.{key} IS NULL"""
        a, b = query(my, sql), query(pg, sql)
        print(f"{child+'.'+field:39} {parent+'.'+key:29} {len(a):7} {len(b):10}")
        if a or b:
            failures.append((child, field, a[:3], b[:3]))
    require(not failures, f"Chei orfane MariaDB/PostgreSQL: {failures}")
    print("PASS ORPHANS | 11 relații, 0 orfani în ambele baze")


# The two branches mirror the A1 view. Bind both dates, with no writes to the replica.
POINT = """
WITH p AS (
    SELECT club_id AS subject_id, CAST(%s AS DATE) AS valid_at, CAST(%s AS {stamp}) AS known_at
    FROM club WHERE club_code='CL01'
)
SELECT 'HEAD_COACH' AS fact_kind, c.club_code, h.coach_code AS subject_code, h.full_name,
       NULL AS agreement_kind, NULL AS salary_eur, v.version_id, v.valid_from, v.valid_to,
       v.tx_from, v.tx_to, v.tx_id
FROM head_coach_role_version v
JOIN head_coach_role a USING(role_id)
JOIN club c USING(club_id)
JOIN coach h USING(coach_id)
JOIN p ON a.club_id=p.subject_id
WHERE v.valid_from <= p.valid_at AND p.valid_at < v.valid_to
  AND v.tx_from <= p.known_at AND p.known_at < v.tx_to
UNION ALL
SELECT 'CONTRACT', f.club_code, f.player_code, f.player_name, f.agreement_kind, f.salary_eur,
       f.version_id, f.valid_from, f.valid_to, f.tx_from, f.tx_to, f.tx_id
FROM v_p3_contract_facts f JOIN p ON f.club_id=p.subject_id
WHERE f.valid_from <= p.valid_at AND p.valid_at < f.valid_to
  AND f.tx_from <= p.known_at AND p.known_at < f.tx_to
ORDER BY fact_kind, subject_code, version_id
"""
T18 = datetime(2026, 3, 10, 14)
T19 = datetime(2026, 3, 15, 11)
CLOSED = "9999-12-31 23:59:59.999999"


def q6(my, pg):
    reference = normalized(json.loads(line, parse_float=Decimal) for line in sys.stdin if line.strip())
    require(len(reference) == 24, "Lipsesc cele 3 × 8 rânduri ale vederii originale. Folosiți make q6.")
    micro = timedelta(microseconds=1)
    checks = [(datetime(2026, 3, day, 12), coach) for day, coach in [(5, "H01"), (12, "H02"), (16, "H01")]]
    checks += [(T18-micro, "H01"), (T18, "H02"), (T19-micro, "H02"), (T19, "H01")]
    print("Q6 | CL01 | valid_at=2026-03-02 | UTC | intervale [început, sfârșit)")
    print("known_at                   | MariaDB               | PostgreSQL            | rânduri | SHA-256")
    for i, (known_at, expected) in enumerate(checks):
        args = ("2026-03-02", known_at.strftime("%Y-%m-%d %H:%M:%S.%f"))
        a = normalized(query(my, POINT.format(stamp="DATETIME(6)"), args))
        b = normalized(query(pg, POINT.format(stamp="TIMESTAMP(6)"), args))
        require(a == b, f"Q6 diferă la {known_at}: {a!r} / {b!r}")
        require(len(a) == 8 and all(len(row) == 12 and row[1] == "CL01" for row in a)
                and [r[2] for r in a if r[0] == "CONTRACT"] == [f"P{n:03}" for n in range(6, 13)]
                and a[-1][0] == "HEAD_COACH" and a[-1][2] == expected, f"Q6 neașteptat la {known_at}")
        if i < 3:
            require(a == reference[i*8:i*8+8], f"Diferență față de vederea originală la {known_at}")
        if i == 2:
            for db in (my, pg):
                stored = query(db, "SELECT * FROM v_q6_bitemporal_point ORDER BY fact_kind,subject_code,version_id")
                require(normalized(stored) == a, "Parametrii finali sau vederea Q6 diferă")
        print(f"{args[1]} | {' '.join(a[-1][2:4]):21} | {' '.join(b[-1][2:4]):21} | "
              f"{len(a):2}/{len(b):2}   | {digest(a)[:16]}")
        if i == 2:
            print("Limitele T18 și T19, cu o microsecundă înainte și exact la înregistrare")
    print("PASS Q6 | H01 → H02 → H01 | 3 × 8 rânduri × 12 coloane, inclusiv P006–P012")
    print("Vederea A1 verificată cu ROLLBACK | 4 teste suplimentare de frontieră")


def numeric_id(raw):
    # MariaDB BIGINT UNSIGNED is a Connect Decimal with scale 0.
    return int.from_bytes(base64.b64decode(raw, validate=True), "big", signed=True)


def trace(my, pg):
    ctx = list(messages("tc_write_context"))
    after = next(f for f in ctx[0][2]["schema"]["fields"] if f["field"] == "after")
    armed = next(f["type"] for f in after["fields"] if f["field"] == "armed")
    values = {v["payload"]["after"]["armed"] for _, _, v in ctx if v["payload"]["after"]}
    require(armed == "int16" and values == {0, 1}, "Conversia lui armed necesită revizuire")
    print(f"tc_write_context.armed | {armed} | valori {sorted(values)} | "
          f"{dict(Counter(v['payload']['op'] for _, _, v in ctx))} | fără tombstone-uri")
    sql = """SELECT v.version_id, v.role_id, h.coach_code, v.valid_from, v.valid_to,
                    v.tx_from, v.tx_to, v.tx_id
             FROM head_coach_role_version v JOIN head_coach_role r USING(role_id)
             JOIN club c USING(club_id) JOIN coach h USING(coach_id)
             WHERE c.club_code='CL01' ORDER BY v.tx_from,v.valid_from"""
    rows = normalized(query(pg, sql))
    require(rows == normalized(query(my, sql)) and len(rows) == 5, "Istoric CL01 incomplet")
    print("CL01 | version_id, role_id, antrenor, valid_from, valid_to, tx_from, tx_to, tx_id")
    for row in rows:
        print(" | ".join(map(str, row)))
    old = {r[0] for r in rows if r[5] == str(T18) + ".000000"}
    new = {r[0] for r in rows if r[5] == str(T19) + ".000000"}
    require(len(old) == len(new) == 2 and rows[1][4] == rows[2][3] == "2026-03-01"
            and rows[3][4] == rows[4][3] == "2026-03-03", "Frontieră VT incorectă")
    seen = set()
    for offset, key, value in messages("head_coach_role_version"):
        p = value["payload"]
        before, after = p["before"], p["after"]
        if not after or numeric_id(after["role_id"]) != rows[0][1]:
            continue
        version = numeric_id(key["payload"]["version_id"])
        require(version == numeric_id(after["version_id"]), "Cheia evenimentului diferă de rând")
        op = p["op"]
        if (op, version) not in ({("u", v) for v in old} | {("c", v) for v in new}):
            continue
        stamp = lambda raw: datetime(1970, 1, 1) + timedelta(microseconds=raw)
        if op == "u":
            require(stamp(before["tx_to"]) == datetime.fromisoformat(CLOSED)
                    and stamp(after["tx_to"]) == T19
                    and {**before, "tx_to": after["tx_to"]} == after, "Închidere TT incorectă")
        else:
            require(before is None and stamp(after["tx_from"]) == T19
                    and stamp(after["tx_to"]) == datetime.fromisoformat(CLOSED), "Inserare T19 incorectă")
        seen.add((op, version))
        print(f"T19 | offset={offset} op={op} version_id={version} | "
              f"tx_from={stamp(after['tx_from'])} tx_to={stamp(after['tx_to'])}")
    require(len(seen) == 4, "Lipsesc actualizări sau inserări T19 în Kafka")
    print("PASS TRACE | T19 a închis două versiuni T18 și a inserat două versiuni corectate")
