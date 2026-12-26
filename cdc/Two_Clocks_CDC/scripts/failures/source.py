"""Student 1. Connector outage, additive DDL and a controlled physical delete."""

import json
import time

from .lab import SOURCE, check, utc


def connect_down(lab):
    # Wait until the source has persisted a resumable binlog position.
    for _ in range(20):
        saved = lab.api(f"/connectors/{SOURCE}/offsets")["offsets"]
        if saved and saved[0]["offset"].get("file"):
            break
        time.sleep(1)
    check(saved and saved[0]["offset"].get("file"), "Lipsește poziția sursei")
    lab.log("GET offsets înainte de oprire | " + json.dumps(saved))
    lab.dc("stop", "connect")
    check(not lab.dc("ps", "--status", "running", "-q", "connect", quiet=True), "Connect este activ")
    for i in range(1, 4):
        lab.event(i)
    check(lab.my(lab.marker_sql()) == "3" and lab.pg(lab.marker_sql()) == "0",
          "Starea în timpul întreruperii este neașteptată")
    lab.log("Întrerupere confirmată | 3 tranzacții noi la sursă, 0 la destinație")
    restart = utc()
    lab.dc("start", "connect")
    lab.endpoint()
    lab.wait_running()
    lab.make("wait-sync")
    lab.pair(lab.marker_sql(), "3")
    lab.make("status")
    raw = lab.logs(r"previous offset|snapshot has been found|registered.*binlog|connected to binlog|"
                   r"Registering binlog reader|Snapshot completed   |Stopped.*connector",
                   since=restart)
    check("previous offset" in raw.lower() and "Connected to binlog" in raw
          and "Finished exporting" not in raw, "Reluarea din binlog nu a fost confirmată")
    sample = lab.call(["scripts/consume.sh", "a1_connect_offsets"],
                      env=dict(lab.env, MAX_MESSAGES="5", IDLE_TIMEOUT_MS="6000"),
                      label="MAX_MESSAGES=5 IDLE_TIMEOUT_MS=6000 scripts/consume.sh a1_connect_offsets",
                      timeout=45)
    check(SOURCE in sample and "file" in sample, "Mesaje offset absente")
    after = lab.api(f"/connectors/{SOURCE}/offsets")["offsets"]
    lab.log("GET offsets după reluare | " + json.dumps(after))
    check(after and saved != after, "Poziția nu a avansat")
    lab.log("OBSERVAȚIE | Cele trei tranzacții au fost recuperate din binlog fără export nou.")


def schema_change(lab):
    lab.trace_sql()
    lab.my("""ALTER TABLE player ADD COLUMN note VARCHAR(100);
INSERT INTO player(player_code,full_name,birth_date,note)
VALUES ('CDC5-P','Jucător de probă','2000-05-01','Transfer de probă 5.2');""")
    lab.make("wait-sync")
    lab.pair("SELECT player_code,note FROM player WHERE player_code='CDC5-P';",
             "CDC5-P\tTransfer de probă 5.2")
    column = ("SELECT data_type FROM information_schema.columns WHERE table_name='player' "
              "AND column_name='note' AND table_schema='public';")
    kind = lab.pg(column)
    check(kind, "Coloana note lipsește în PostgreSQL")
    lab.make("status")
    # A subsequent update proves that an event with the smaller schema arrived.
    lab.my("""ALTER TABLE player DROP COLUMN note;
UPDATE player SET full_name='Jucător actualizat' WHERE player_code='CDC5-P';""")
    sql = "SELECT full_name FROM player WHERE player_code='CDC5-P';"
    for _ in range(60):
        if lab.pg(sql, quiet=True) == "Jucător actualizat":
            break
        time.sleep(1)
    lab.pair(sql, "Jucător actualizat")
    check(lab.pg(column) == kind, "Coloana a dispărut și pe replică")
    lab.make("verify", expect="player | DIFF coloane")
    lab.logs(r"adding column|player|WorkerSinkTask.*[1-9]\d* records|records sent during", 12)
    lab.logs(r"(ALTER TABLE|INSERT INTO).*player", service="postgres")
    lab.pg("ALTER TABLE public.player DROP COLUMN note;")
    lab.log(f"OBSERVAȚIE | note a apărut automat ca {kind}. Actualizarea a ajuns după DROP, "
            "dar coloana a rămas pe replică. DIFF confirmat, apoi coloana a fost eliminată manual.")


def physical_delete(lab):
    lab.guard()
    lab.trace_sql()
    check(lab.number == 3 and lab.owned, "Este necesară o instanță nouă pentru 5.3")
    check(lab.my("SELECT DATABASE();") == "two_clocks", "Bază sursă neașteptată")
    check(lab.my("SELECT COUNT(*) FROM information_schema.innodb_trx WHERE trx_rows_modified>0;") == "0",
          "Altă tranzacție modifică sursa")
    anchor = " FROM v_p3_contract_facts WHERE player_code='P060' AND club_code='CL06'"
    historical = "SELECT version_id" + anchor + " AND tx_from='2026-04-10 14:00:00' AND tx_to='2026-04-25 10:00:00';"
    old_id = lab.pair(historical)
    check(old_id.isdigit(), "Versiunea istorică T21 nu este unică")
    lab.pair("SELECT COUNT(*)" + anchor + " AND tx_to='9999-12-31 23:59:59.999999';", "0")
    marker = lab.event(1, loan=True)
    lab.make("wait-sync")
    selected = lab.pair("SELECT version_id,tx_id" + anchor +
                        f" AND tx_id=(SELECT tx_id FROM tx_registry WHERE reason='{marker}');")
    version_id, tx_id = map(int, selected.split("\t"))
    check(version_id != int(old_id), "Cheia de test trebuie să fie nouă")
    delete = (f"DELETE FROM contract_version WHERE version_id={version_id} AND tx_id={tx_id} "
              f"AND tx_id=(SELECT tx_id FROM tx_registry WHERE reason='{marker}') LIMIT 1;")
    lab.my("START TRANSACTION;\n" + delete + "\nROLLBACK;", expect="TC_DELETE")
    show = "SHOW CREATE TRIGGER tr_contract_version_delete;"
    saved = lab.my(show).split("\t")
    _, mode, statement, charset, collation, _ = saved[:6]
    ddl = statement.replace(r"\n", "\n").replace(r"\t", "\t")
    check("TC_DELETE" in ddl and "tr_contract_version_delete" in ddl and
          charset == "utf8mb4" and collation == "utf8mb4_unicode_ci", "Definiție neașteptată")
    # The protected A1 tables on the main project never pass the isolated project guard.
    lab.guard()
    lab.my("DROP TRIGGER tr_contract_version_delete;")
    try:
        check(lab.my(delete + "\nSELECT ROW_COUNT();") == "1", "Nu s-a șters exact versiunea sintetică")
    finally:
        lab.my(f"SET SESSION sql_mode='{mode}';\nSET NAMES {charset} COLLATE {collation};\n"
               f"DELIMITER $$\n{ddl}$$\nDELIMITER ;")
        restored = lab.my(show).split("\t")
        check(saved[:6] == restored[:6], "Definiția triggerului nu a fost restaurată")
        lab.log("Protecția TC_DELETE a fost restaurată și comparată cu definiția inițială.")
    lab.make("wait-sync")
    lab.pair(f"SELECT COUNT(*) FROM contract_version WHERE version_id={version_id};", "0")
    lab.pair(historical, old_id)
    lab.records("delete", old_id, version_id)
    lab.logs(r"contract_version|DELETE event|WorkerSinkTask.*[1-9]\d* records|records sent during", 12)
    lab.logs(r"(DELETE FROM|INSERT INTO).*contract_version", service="postgres")
    lab.log(f"OBSERVAȚIE | Versiunea sintetică {version_id} a dispărut. Versiunea {old_id} "
            "închisă de T25 rămâne interogabilă pe ambele sisteme.")


CASES = {1: connect_down, 2: schema_change, 3: physical_delete}
