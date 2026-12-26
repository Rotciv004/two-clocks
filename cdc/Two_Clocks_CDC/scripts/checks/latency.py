"""UTC propagation time. Only the source receives INSERT and DELETE statements."""

from time import monotonic, sleep

from .replica import compare, mariadb, query, require, snapshots
from .stream import check_tasks, messages, wait_sync


def measure(my, pg):
    check_tasks()
    with snapshots(my, pg):
        counts, _ = compare(my, pg, verbose=False)
        require(counts.get("latency_probe") == 0, "Sonda nu este goală. Datele existente au fost păstrate.")
        require(counts["tx_registry"] == 38, "Sonda se măsoară după T38")
    with mariadb(app=True) as app:
        require(app.autocommit, "Fiecare probă necesită commit separat")
        print("20 de inserări în MariaDB, una pe secundă | UTC_TIMESTAMP(6)")
        start = monotonic()
        for i in range(1, 21):
            sleep(max(0, start + i - 1 - monotonic()))
            query(app, "INSERT INTO latency_probe(id,sent) VALUES(%s, UTC_TIMESTAMP(6))", (i,))
        sleep(max(0, start + 20 - monotonic()))
        wait_sync(my, pg)
        sample = query(pg, """SELECT id, sent, arrived, extract(epoch FROM arrived-sent)*1000 AS ms
                              FROM latency_probe ORDER BY id""")
        require([r[0] for r in sample] == list(range(1, 21)), "ID-uri lipsă în PostgreSQL")
        print("id | sent (UTC)                 | arrived (UTC)              | ms")
        for i, sent, arrived, ms in sample:
            print(f"{i:2} | {sent:%Y-%m-%d %H:%M:%S.%f} | {arrived:%Y-%m-%d %H:%M:%S.%f} | {ms:.3f}")
        n, median, maximum, minimum = query(pg, """
            WITH samples AS (SELECT extract(epoch FROM arrived-sent)*1000 AS ms FROM latency_probe)
            SELECT COUNT(*), percentile_cont(0.5) WITHIN GROUP (ORDER BY ms), MAX(ms), MIN(ms)
            FROM samples""")[0]
        print(f"LATENCY | n={n} | median_ms={median:.4f} | max_ms={maximum:.3f} | min_ms={minimum:.3f}")
        require(n == 20 and minimum >= 0, "Măsurare invalidă. Probele au fost păstrate.")
        # Restrict the cleanup to the 20 rows actually measured. A concurrent change aborts it.
        query(app, "START TRANSACTION")
        try:
            current = query(app, "SELECT id, sent FROM latency_probe ORDER BY id FOR UPDATE")
            require(current == [r[:2] for r in sample], "Sonda a fost modificată în timpul măsurării")
            query(app, "DELETE FROM latency_probe WHERE id BETWEEN 1 AND 20")
            app.commit()
        except Exception:
            app.rollback()
            raise
    wait_sync(my, pg)
    for db in (my, pg):
        require(query(db, "SELECT COUNT(*) FROM latency_probe") == [(0,)], "Ștergeri incomplete")
    deleted = {k["payload"]["id"] for _, k, v in messages("latency_probe")
               if v["payload"]["op"] == "d"}
    require(deleted == set(range(1, 21)), "Lipsesc evenimente Kafka de ștergere")
    print("PASS LATENCY | 20 chei cu op=d | MariaDB 0 | PostgreSQL 0")
