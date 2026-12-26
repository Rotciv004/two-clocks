"""Read the two catalogs and compare primary keys and complete, typed rows."""

import hashlib
import json
import re
from contextlib import contextmanager
from datetime import date, datetime
from decimal import Decimal
from pathlib import Path
from urllib.parse import urlparse

import mysql.connector
import psycopg

from .verify_t01 import TABLES, VERSIONS

SOURCE = json.loads(Path("/config/source.json").read_text())
SINK = json.loads(Path("/config/sink.json").read_text())
PROBE = "latency_probe"


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def mariadb(app=False):
    cfg = SOURCE["config"]
    return mysql.connector.connect(
        host=cfg["database.hostname"], port=int(cfg["database.port"]),
        user="app" if app else cfg["database.user"],
        password="app" if app else cfg["database.password"],
        database=cfg["database.include.list"], charset="utf8mb4",
        collation="utf8mb4_unicode_ci", time_zone="+00:00",
        connection_timeout=10, autocommit=True)


def postgres():
    cfg = SINK["config"]
    url = urlparse(cfg["connection.url"].removeprefix("jdbc:"))
    return psycopg.connect(host=url.hostname, port=url.port, dbname=url.path.lstrip("/"),
                           user=cfg["connection.username"], password=cfg["connection.password"],
                           options="-c timezone=UTC -c default_transaction_read_only=on",
                           connect_timeout=10, autocommit=True)


def query(db, sql, args=None):
    with db.cursor() as cur:
        cur.execute(sql, args)
        return cur.fetchall() if cur.description else []


@contextmanager
def snapshots(my, pg):
    try:
        query(my, "START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY")
        query(pg, "BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
        yield
    finally:
        query(my, "ROLLBACK")
        query(pg, "ROLLBACK")


def norm(v):
    # JSON null is distinct from the string "NULL". Preserve integer keys and cents.
    if isinstance(v, datetime):
        return v.isoformat(sep=" ", timespec="microseconds")
    if isinstance(v, date):
        return v.isoformat()
    if isinstance(v, Decimal):
        return int(v) if v.as_tuple().exponent == 0 else format(v, "f")
    if isinstance(v, (bytes, bytearray, memoryview)):
        return {"hex": bytes(v).hex()}
    return v


def normalized(rows):
    return [tuple(map(norm, row)) for row in rows]


def digest(item):
    raw = json.dumps(item, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    return hashlib.sha256(raw.encode("utf-8")).hexdigest()


def catalog(db, schema):
    cols = query(db, """
        SELECT c.table_name, c.column_name
          FROM information_schema.columns c
          JOIN information_schema.tables t USING(table_schema,table_name)
         WHERE c.table_schema=%s AND t.table_type='BASE TABLE'
         ORDER BY c.table_name,c.ordinal_position""", (schema,))
    # MariaDB's SELECT-only user can read KEY_COLUMN_USAGE directly, while
    # TABLE_CONSTRAINTS may hide constraints. PostgreSQL uses named PKs.
    keys_sql = """
        SELECT table_name, column_name FROM information_schema.key_column_usage
        WHERE table_schema=%s AND constraint_name='PRIMARY'
        ORDER BY table_name,ordinal_position""" if schema != "public" else """
        SELECT k.table_name, k.column_name
          FROM information_schema.key_column_usage k
          JOIN information_schema.table_constraints c
            ON c.constraint_schema=k.constraint_schema AND c.constraint_name=k.constraint_name
           AND c.table_name=k.table_name AND c.table_schema=k.table_schema
         WHERE k.table_schema=%s AND c.constraint_type='PRIMARY KEY'
         ORDER BY k.table_name,k.ordinal_position"""
    keys = query(db, keys_sql, (schema,))
    inventory = {}
    for table, field in cols:
        require(re.fullmatch(r"[a-z][a-z0-9_]*", table), f"Nume de tabel neașteptat {table!r}")
        inventory.setdefault(table, []).append(field)
    primary = {table: [] for table in inventory}
    for table, field in keys:
        primary[table].append(field)
    return inventory, primary


def read_rows(db, name, columns, pk):
    rows = normalized(query(db, f"SELECT * FROM {name}"))
    positions = [columns.index(k) for k in pk]
    indexed = {tuple(row[i] for i in positions): row for row in rows}
    require(len(indexed) == len(rows), f"{name} | chei duplicate")
    return indexed


def fingerprint(columns, rows):
    return digest([columns, [rows[k] for k in sorted(rows)]])


def first_difference(columns, left, right):
    for key in sorted(left.keys() | right.keys()):
        if key not in left or key not in right:
            return f"PK={key} absentă în {'MariaDB' if key not in left else 'PostgreSQL'}"
        if left[key] != right[key]:
            diffs = [f"{c}={a!r} / {b!r}" for c, a, b in zip(columns, left[key], right[key]) if a != b]
            return f"PK={key} " + ", ".join(diffs)
    return "reprezentări diferite"


def compare(my, pg, verbose=True):
    """Compare every base table. Only arrived and an empty pre-created probe are local."""
    left, lp = catalog(my, SOURCE["config"]["database.include.list"])
    right, rp = catalog(pg, "public")
    missing = TABLES.keys() - left.keys()
    require(not missing, f"Tabele A1 lipsă în MariaDB: {sorted(missing)}")
    expected = left.keys() | {PROBE}
    require(expected == right.keys(), f"Inventar PostgreSQL diferit: {sorted(expected ^ right.keys())}")
    require(right[PROBE] == ["id", "sent", "arrived"] and rp[PROBE] == ["id"],
            "Schema sondei PostgreSQL este incorectă")
    if PROBE in left:
        require(left[PROBE] == ["id", "sent"], "Schema sondei MariaDB este incorectă")
    if verbose:
        print(f"{'Tabel':27} {'MariaDB':>7} {'PG':>5}  {'SHA-256 sursă':16} {'SHA-256 replică':16} Rezultat")
    counts, hashes, errors = {}, {}, []
    for name in sorted(left):
        cols, pk = left[name], lp[name]
        dest = right[name][:-1] if name == PROBE else right[name]
        if not pk or pk != rp[name] or (name in TABLES and ",".join(pk) != TABLES[name][1]):
            errors.append(f"{name} | DIFF PK {pk} / {rp[name]}")
            continue
        if cols != dest:
            errors.append(f"{name} | DIFF coloane {cols} / {dest}")
            continue
        a = read_rows(my, name, cols, pk)
        b = read_rows(pg, name, right[name], pk)
        if name == PROBE:
            require(all(row[-1] is not None for row in b.values()), "Lipsește ora de sosire")
            b = {k: row[:-1] for k, row in b.items()}
        ha, hb = fingerprint(cols, a), fingerprint(dest, b)
        same = len(a) == len(b) and ha == hb and a == b
        if verbose:
            print(f"{name:27} {len(a):7} {len(b):5}  {ha[:16]} {hb[:16]} {'OK' if same else 'DIFF'}")
        if not same:
            errors.append(f"{name} | {first_difference(cols, a, b)}")
        counts[name], hashes[name] = len(a), ha
    if PROBE not in left:
        require(query(pg, "SELECT COUNT(*) FROM latency_probe")[0][0] == 0, "Sondă locală populată")
        if verbose:
            print("latency_probe | pregătită doar în PostgreSQL, 0 rânduri")
    require(not errors, "\n".join(errors))
    if verbose:
        print(f"ALL TABLES MATCH | {len(counts)} tabele comune | {sum(counts.values())} rânduri pe fiecare SGBD")
    return counts, hashes


def checkpoint(my, pg, counts, stage):
    if stage == "T01":
        require(counts == {t: v[0] for t, v in TABLES.items()}, "Număr incorect de rânduri la T01")
        require(query(my, "SELECT LEFT(reason,3) FROM tx_registry") == [("T01",)], "Lipsește T01")
        return
    require(stage == "T38", "Etapă necunoscută")
    labels = [r[0] for r in query(my, "SELECT LEFT(reason,3) FROM tx_registry ORDER BY tx_time")]
    require(labels == [f"T{i:02}" for i in range(1, 39)], "Cronologia T01–T38 este incompletă")
    require(sum(counts[t] for t in TABLES) == 374 and counts["tx_event_tag"] == 53
            and counts["tc_write_context"] == 0, "Inventar T38 incorect")
    versions = " UNION ALL ".join(f"SELECT tx_to FROM {t}" for t in VERSIONS)
    for db in (my, pg):
        result = query(db, f"""SELECT COUNT(*), SUM(CASE WHEN tx_to='9999-12-31 23:59:59.999999'
                            THEN 1 ELSE 0 END) FROM ({versions}) v""")
        require(result == [(131, 99)], f"Versiuni T38 incorecte {result}")
    print("T38 | 38 tranzacții | 53 etichete | 131 versiuni (99 deschise, 32 închise)")
    for code, club, player, budget, salary in [
            ("T34", "CL04", "P037", 1430000, 1570), ("T35", "CL05", "P049", 1540000, 1740)]:
        sql = """SELECT DISTINCT t.tx_id, v.budget_eur, f.salary_eur
                   FROM tx_registry t JOIN club_version v ON v.tx_id=t.tx_id
                   JOIN club c ON c.club_id=v.club_id
                   JOIN v_p3_contract_facts f ON f.tx_id=t.tx_id AND f.club_id=c.club_id
                  WHERE LEFT(t.reason,3)=%s AND c.club_code=%s AND f.player_code=%s
                    AND v.budget_eur=%s AND f.salary_eur=%s"""
        args = (code, club, player, budget, salary)
        rows = query(my, sql, args)
        require(len(rows) == 1 and rows == query(pg, sql, args), f"{code} | buget și salariu")
        print(f"{code} | tx_id={rows[0][0]} comun | {club} {budget} EUR | {player} {salary} EUR")
