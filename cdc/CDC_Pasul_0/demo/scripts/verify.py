"""Compare source (MySQL) and target (PostgreSQL) table by table:
row counts and an order-independent hash of every row. Run via `make verify`."""
import os, hashlib, sys
import mysql.connector
import psycopg

SRC_DB = os.environ.get("SOURCE_DB", "university")
TGT_DB = os.environ.get("TARGET_DB", "target")

my = mysql.connector.connect(host=os.environ.get("MYSQL_HOST", "mysql"), user="root",
                             password=os.environ.get("MYSQL_ROOT_PASSWORD", "root"), database=SRC_DB)
pg = psycopg.connect(host=os.environ.get("PG_HOST", "postgres"), user="postgres",
                     password=os.environ.get("POSTGRES_PASSWORD", "postgres"), dbname=TGT_DB)

def tables_mysql():
    c = my.cursor(); c.execute("SELECT table_name FROM information_schema.tables WHERE table_schema=%s AND table_type='BASE TABLE' ORDER BY 1", (SRC_DB,))
    return [r[0] for r in c]

def pk_mysql(t):
    c = my.cursor(); c.execute("""SELECT column_name FROM information_schema.key_column_usage
        WHERE table_schema=%s AND table_name=%s AND constraint_name='PRIMARY' ORDER BY ordinal_position""", (SRC_DB, t))
    return [r[0] for r in c]

def norm(v):
    # normalise engine-specific representations before hashing
    if v is None: return "NULL"
    if isinstance(v, float): return repr(round(v, 9))
    if hasattr(v, "isoformat"): return v.isoformat(sep=" ") if hasattr(v, "hour") else v.isoformat()
    if isinstance(v, (bytes, bytearray, memoryview)): return bytes(v).hex()
    return str(v)

def rows(cur, sql):
    cur.execute(sql)
    return [tuple(norm(v) for v in r) for r in cur.fetchall()]

def table_hash(rws):
    h = hashlib.sha256()
    for r in sorted(rws): h.update("|".join(r).encode()); h.update(b"\n")
    return h.hexdigest()[:16]

ok = True
print(f"{'table':28s} {'mysql rows':>10s} {'pg rows':>8s}  match")
for t in tables_mysql():
    pk = pk_mysql(t) or ["1"]
    order = ", ".join(pk)
    try:
        a = rows(my.cursor(), f"SELECT * FROM `{t}` ORDER BY {order}")
        b = rows(pg.cursor(), f'SELECT * FROM "{t}" ORDER BY {order}')
    except Exception as e:
        print(f"{t:28s} {'?':>10s} {'?':>8s}  ERROR {str(e).splitlines()[0]}"); ok = False; continue
    same = len(a) == len(b) and table_hash(a) == table_hash(b)
    ok &= same
    print(f"{t:28s} {len(a):>10d} {len(b):>8d}  {'OK' if same else 'DIFF'}")
    if not same and len(a) == len(b):
        for ra, rb in zip(sorted(a), sorted(b)):
            if ra != rb:
                print("   first differing row:\n     mysql:", ra, "\n     pg   :", rb); break
print("\nALL TABLES MATCH" if ok else "\nDIFFERENCES FOUND", file=sys.stderr)
sys.exit(0 if ok else 1)
