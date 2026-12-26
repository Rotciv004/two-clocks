"""Student 2. Destination outage, rejected data and sink restart during writes."""

import time
from concurrent.futures import ThreadPoolExecutor
from threading import Event

from .lab import check, utc


def target_down(lab):
    lab.dc("stop", "postgres")
    check(not lab.dc("ps", "--status", "running", "-q", "postgres", quiet=True),
          "PostgreSQL este încă activ")
    for i in range(1, 4):
        lab.event(i)
    check(lab.my(lab.marker_sql()) == "3", "Tranzacții lipsă în MariaDB")
    lab.records("markers", 4, 3)
    lab.make("status")
    lab.logs(r"connection.*(refused|failed|closed|reset|broken)|PSQLException|retry|retriable|ERROR|Caused by:", 12)
    start = time.monotonic()
    lab.dc("start", "postgres")
    restarted = False
    while time.monotonic() - start < 150:
        state = lab.status()
        failed = any(t["state"] == "FAILED" for t in state["tasks"])
        try:
            visible = lab.pg(lab.marker_sql(), quiet=True)
        except RuntimeError as exc:
            if not any(w in str(exc).lower() for w in ("starting up", "connection", "socket", "not running")):
                raise
            time.sleep(0.25)
            continue
        if failed and not restarted:
            lab.make("status")
            lab.restart()
            restarted = True
        if visible == "3":
            break
        time.sleep(0.25)
    else:
        raise TimeoutError("PostgreSQL nu a recuperat cele trei tranzacții")
    seen = time.monotonic() - start
    lab.log(f"3/3 marcaje vizibile după {seen:.3f} s de la comanda de pornire")
    lab.make("verify")
    verified = time.monotonic() - start
    lab.make("wait-sync")
    stable = time.monotonic() - start
    lab.logs(r"connection.*(refused|failed|broken)|PSQLException|retry|retriable|restarting|"
             r"Failed to flush|Connected to|records sent during|Started.*JdbcSink", 14)
    lab.log(f"OBSERVAȚIE | Marcaje {seen:.3f} s | verificare integrală {verified:.3f} s | "
            f"două verificări stabile și lag=0 la {stable:.3f} s | restart doar task eșuat={restarted}")


def constraint_error(lab):
    maximum = lab.pair("SELECT MAX(budget_eur) FROM club_version;")
    check(float(maximum) <= 2000000, "Limita ar respinge datele inițiale")
    constraint = "ck_cdc5_club_budget_cap"
    lab.pg(f"ALTER TABLE club_version ADD CONSTRAINT {constraint} CHECK (budget_eur <= 2000000);")
    try:
        lab.event(1, budget="2100000.00")
        high = "SELECT COUNT(*) FROM club_version WHERE budget_eur=2100000.00;"
        check(lab.my(high) == "1", "Bugetul de probă nu a fost confirmat")
        deadline = time.monotonic() + 150
        while time.monotonic() < deadline:
            tasks = lab.status()["tasks"]
            if any(task["state"] == "FAILED" for task in tasks):
                break
            time.sleep(1)
        else:
            raise TimeoutError("Taskul nu a ajuns în FAILED în 150 s")
        lab.make("status")
        raw = lab.logs(r"ck_cdc5_club_budget_cap|check constraint|Caused by:|unrecoverable|Retrying", 14)
        check(constraint in raw or any(constraint in t.get("trace", "") for t in tasks),
              "Cauza erorii JDBC nu a fost confirmată")
        lab.event(2, loan=True)
        lab.records("markers", 5, 2)
        good = ("SELECT COUNT(*) FROM contract_version v JOIN tx_registry t ON t.tx_id=v.tx_id "
                "WHERE t.reason='CDC5.5.02' AND v.salary_eur=650.25;")
        check(lab.my(good) == "1" and lab.pg(good) == "0" and lab.pg(high) == "0",
              "Nu s-a confirmat blocarea celeilalte tabele")
        lab.make("status")
        lab.log("Task FAILED | contract valid confirmat la sursă, absent în PostgreSQL")
    finally:
        lab.pg(f"ALTER TABLE club_version DROP CONSTRAINT {constraint};")
    lab.restart()
    lab.wait_running()
    lab.make("wait-sync")
    lab.pair(high, "1")
    lab.pair(good, "1")
    lab.logs(r"restart|Started.*JdbcSink|registered.*sink-postgres-target", 8)
    lab.log("OBSERVAȚIE | După eliminarea restricției suplimentare, bugetul și contractul "
            "au fost recuperate prin repornirea taskului eșuat.")


def redelivery(lab):
    # Instrument the isolated copy only. An AFTER trigger counts committed writes
    # to the immutable source registry, independently of final table equality.
    lab.pg("""BEGIN;
CREATE SCHEMA cdc5_observation AUTHORIZATION tc_sink;
SET LOCAL ROLE tc_sink;
CREATE TABLE cdc5_observation.applied (
    tx_id NUMERIC(20,0), operation TEXT, observed_at TIMESTAMPTZ DEFAULT clock_timestamp()
);
CREATE FUNCTION cdc5_observation.observe() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO cdc5_observation.applied(tx_id,operation) VALUES(NEW.tx_id, TG_OP);
    RETURN NEW;
END $$;
CREATE TRIGGER cdc5_observe AFTER INSERT OR UPDATE ON public.tx_registry
FOR EACH ROW WHEN (NEW.reason LIKE 'CDC5.6.%') EXECUTE FUNCTION cdc5_observation.observe();
COMMIT;""")
    total = 12
    flowing = Event()

    def replay():
        for i in range(1, total+1):
            lab.event(i)
            if i == 3:
                flowing.set()
            time.sleep(0.65)

    try:
        with ThreadPoolExecutor(max_workers=1) as pool:
            writer = pool.submit(replay)
            check(flowing.wait(15) and not writer.done(), "Redarea nu este activă")
            before = lab.my(lab.marker_sql())
            check(0 < int(before) < total, "Incidentul trebuie să aibă loc în timpul redării")
            stamp = utc()
            lab.restart(only_failed=False)
            lab.log(f"Repornire cerută după {before}/{total} confirmări la sursă")
            writer.result()
        lab.wait_running()
        lab.make("wait-sync")
        lab.pair(lab.marker_sql(), str(total))
        lab.records("markers", 6, total)
        amount_sql = """SELECT COUNT(*), COUNT(DISTINCT v.version_id), SUM(v.budget_eur)
FROM club_version v JOIN tx_registry t ON t.tx_id=v.tx_id
WHERE t.reason LIKE 'CDC5.6.%' AND v.valid_from='2026-12-01';"""
        lab.pair(amount_sql, "12\t12\t19800081.00")
        history = lab.pair("""SELECT t.reason,v.budget_eur FROM club_version v
JOIN tx_registry t ON t.tx_id=v.tx_id WHERE t.reason LIKE 'CDC5.6.%'
AND v.valid_from='2026-12-01' ORDER BY t.tx_time;""")
        check(len(history.splitlines()) == total, "Istoric incomplet")
        rows = lab.pg("""SELECT tx_id,operation,COUNT(*) FROM cdc5_observation.applied
GROUP BY tx_id,operation ORDER BY tx_id,operation;""")
        writes = [line.split("\t") for line in rows.splitlines()]
        inserted = sum(int(n) for _, op, n in writes if op == "INSERT")
        repeated = sum(int(n) for _, op, n in writes if op == "UPDATE")
        check(inserted == total and len({key for key, _, _ in writes}) == total, "Chei lipsă în audit")
        raw = lab.logs(r"restart|stopping task sink-postgres-target|sink-postgres-target-0.*(stopped|started|"
                       r"committing offsets|revoking)|starting task sink-postgres-target", 16, since=stamp)
        check("restart" in raw.lower(), "Repornirea nu apare în jurnal")
        lab.log(f"OBSERVAȚIE | {inserted} inserări, {repeated} actualizări ale cheilor de probă "
                "în registrul PostgreSQL. Fiecare cheie are o singură stare finală.")
    finally:
        lab.pg("""BEGIN;
DROP TRIGGER cdc5_observe ON public.tx_registry;
DROP FUNCTION cdc5_observation.observe();
DROP TABLE cdc5_observation.applied;
DROP SCHEMA cdc5_observation;
COMMIT;""")


CASES = {4: target_down, 5: constraint_error, 6: redelivery}
