"""A new Compose project per incident. All database clients run inside that project."""

import json
import os
import re
import shlex
import subprocess
import time
import uuid
from datetime import datetime, timezone
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

SOURCE = "src-mariadb-two-clocks"
SINK = "sink-postgres-target"
EXPECTATIONS = json.loads(Path("scripts/failures/expectations.json").read_text(encoding="utf-8"))


def utc():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def check(ok, reason):
    if not ok:
        raise RuntimeError(reason)


class Lab:
    def __init__(self, number, output):
        self.number = number
        self.project = f"two-clocks-cdc-test-05-{number}-{uuid.uuid4().hex[:10]}"
        self.env = dict(os.environ, COMPOSE_PROJECT_NAME=self.project,
                        COMPOSE_FILE=str(Path("docker-compose.yml").resolve()),
                        TWO_CLOCKS_CONNECT_PORT="0", CONNECT_URL="")
        for key in ("MAKEFLAGS", "MAKEOVERRIDES", "MFLAGS", "STAGE", "COMPOSE_PROFILES"):
            self.env.pop(key, None)
        self.output = output
        self.started = None
        self.owned = False

    def log(self, message):
        line = f"{utc()} | {message}"
        print(line, flush=True)
        print(line, file=self.output, flush=True)

    def call(self, cmd, *, stdin="", label=None, quiet=False, expect=None, timeout=180, env=None):
        if not quiet:
            self.log("$ " + (label if label else shlex.join(cmd)))
        result = subprocess.run(cmd, input=stdin, encoding="utf-8", stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, env=env or self.env, timeout=timeout)
        out = "\n".join(line for line in result.stdout.splitlines()
                        if line != "WARNING: No cpuset support").strip()
        if not quiet and out:
            self.log(out)
        if expect is not None:
            check(result.returncode != 0 and expect in out, f"Eroare așteptată absentă: {expect}")
        elif result.returncode:
            raise RuntimeError(f"Eșec {label or cmd[0]} ({result.returncode}): {out[-1400:]}")
        return out

    def dc(self, *args, **kwargs):
        return self.call(["docker", "compose", *args], **kwargs)

    def make(self, *args, **kwargs):
        return self.call(["make", "--no-print-directory", *args], **kwargs)

    def guard(self):
        check(re.fullmatch(r"two-clocks-cdc-test-05-[1-6]-[a-f0-9]{10}", self.project),
              "Nume de proiect nepermis")
        cfg = json.loads(self.dc("--profile", "tools", "config", "--format", "json", quiet=True))
        check(cfg["name"] == self.project and set(cfg["volumes"]) ==
              {"mariadb-data", "pg-data", "kafka-data", "verify-deps"}, "Proiect neașteptat")
        for group in ("volumes", "networks"):
            for name, spec in cfg[group].items():
                check(not spec.get("external") and spec["name"] == f"{self.project}_{name}",
                      f"Resursă partajată refuzată: {name}")
        for svc in cfg["services"].values():
            for mount in svc.get("volumes", []):
                check((mount["type"] == "volume" and mount["source"] in cfg["volumes"])
                      or mount.get("read_only"), "Montare externă cu scriere refuzată")
        ports = cfg["services"]["connect"]["ports"]
        check(len(ports) == 1 and ports[0]["host_ip"] == "127.0.0.1"
              and str(ports[0].get("published", 0)) == "0", "Port de test neizolat")

    def endpoint(self):
        address = self.dc("port", "connect", "8083", quiet=True)
        check(re.fullmatch(r"127\.0\.0\.1:[1-9]\d*", address) and address != "127.0.0.1:8083",
              f"Adresă de test invalidă {address}")
        self.env["CONNECT_URL"] = "http://" + address
        self.log(f"REST {self.env['CONNECT_URL']} | {self.project}")

    def setup(self):
        self.log(f"TEST 5.{self.number} | {self.project} | S{1 if self.number <= 3 else 2}")
        self.log("PREDICȚIE | " + EXPECTATIONS[str(self.number)])
        self.guard()
        check(not self.dc("ps", "-aq", quiet=True), "Există containere anterioare")
        check(not self.call(["docker", "volume", "ls", "-q", "--filter",
                             "label=com.docker.compose.project=" + self.project], quiet=True),
              "Există volume anterioare")
        self.owned = True
        self.make("up", timeout=300)
        self.endpoint()
        self.make("deps", timeout=300)
        check(self.api("/connectors") == [], "Se aștepta un laborator gol")
        self.make("register")
        self.make("replay", "FILE=timeline/03_timeline.sql")
        self.make("wait-sync", "STAGE=T38")
        self.make("verify", "STAGE=T38")
        self.make("status")
        self.started = utc()
        self.log("T38 verificat. Începe incidentul.")

    def cleanup(self):
        if self.owned:
            self.guard()
            self.dc("--profile", "tools", "down", "--volumes", "--timeout", "20")
            self.owned = False

    def api(self, path, post=False):
        url = self.env["CONNECT_URL"] + path
        if post:
            self.log("$ curl -X POST '" + url + "'")
        with urlopen(Request(url, method="POST" if post else "GET"), timeout=12) as response:
            if post:
                self.log(f"HTTP {response.status}")
            return json.loads(response.read() or b"null")

    def status(self, name=SINK):
        return self.api(f"/connectors/{name}/status")

    def trace_sql(self):
        # Local to the disposable services, after T38. Hide bound parameter values.
        check(self.owned and self.started and self.number in (2, 3), "Proiect de test necesar")
        self.guard()
        self.pg("""ALTER SYSTEM SET log_parameter_max_length = 0;
ALTER SYSTEM SET log_statement = 'mod';
SELECT pg_reload_conf();""")
        for _ in range(10):
            if self.pg("SHOW log_statement; SHOW log_parameter_max_length;", quiet=True) == "mod\n0":
                break
            time.sleep(0.25)
        else:
            raise RuntimeError("Jurnalizarea PostgreSQL nu a pornit")

    def wait_running(self, timeout=100):
        deadline = time.monotonic() + timeout
        previous = None
        while time.monotonic() < deadline:
            try:
                states = {}
                for name in (SOURCE, SINK):
                    state = self.status(name)
                    states[name] = [state["connector"]["state"], *[t["state"] for t in state["tasks"]]]
                if states != previous:
                    self.log("Stare | " + str(states))
                    previous = states
                if all(pair == ["RUNNING", "RUNNING"] for pair in states.values()):
                    return
            except (URLError, TimeoutError, ConnectionError):
                pass
            time.sleep(1)
        raise TimeoutError(f"Conectorii nu sunt activi: {previous}")

    def restart(self, only_failed=True):
        suffix = "&onlyFailed=true" if only_failed else ""
        for attempt in range(5):
            try:
                self.api(f"/connectors/{SINK}/restart?includeTasks=true{suffix}", post=True)
                return
            except HTTPError as exc:
                if exc.code != 409 or attempt == 4:
                    raise
                time.sleep(2)

    def my(self, sql, *, app=False, quiet=False, expect=None):
        auth = "export MYSQL_PWD=app" if app else 'export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"'
        user = "app" if app else "root"
        return self.dc("exec", "-T", "mariadb", "sh", "-ec",
                       f"{auth}; exec mariadb --skip-reconnect -u{user} -NB "
                       "--default-character-set=utf8mb4 two_clocks",
                       label=f"mariadb -u{user} two_clocks << SQL\n{sql}", stdin=sql + "\n",
                       quiet=quiet, expect=expect)

    def pg(self, sql, **kwargs):
        return self.dc("exec", "-T", "postgres", "psql", "-XAtq", "-v", "ON_ERROR_STOP=1",
                       "-U", "postgres", "-d", "target", "-F", "\t", stdin=sql + "\n",
                       label="psql -U postgres -d target << SQL\n" + sql, **kwargs)

    def pair(self, sql, expected=None):
        a, b = self.my(sql), self.pg(sql)
        check(a == b and (expected is None or a == expected), f"Rezultat diferit: {a!r} / {b!r}")
        return a

    def records(self, *args):
        return self.dc("--profile", "tools", "run", "--rm", "--no-deps", "-T",
                       "verify", "incident-events", *map(str, args))

    def event(self, i, budget=None, loan=False):
        marker = f"CDC5.{self.number}.{i:02}"
        if loan:
            operation = ("CALL sp_assert_fact('CONTRACT','CL06','P060','2026-12-01',"
                         "'2027-01-01','LOAN','650.25',NULL);")
        else:
            amount = budget or f"{1650000+i}.25"
            operation = ("CALL sp_correct_fact('CLUB','CL06',NULL,'2026-12-01',"
                         f"'9999-12-31',NULL,'{amount}','FC Târnava');")
        self.my(f"""SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET time_zone='+00:00';
DELIMITER $$
BEGIN NOT ATOMIC
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN CALL sp_abort_event(); SET @sim_now=NULL; RESIGNAL; END;
  SET @sim_now='2026-09-21 10:00:{i:02}.123456';
  CALL sp_begin_event('Laborator CDC','{marker}','{"E3" if loan else "E2"}');
  {operation}
  CALL sp_commit_event();
  SET @sim_now=NULL;
END$$
DELIMITER ;
SELECT tx_id, reason, tx_time FROM tx_registry WHERE reason='{marker}';""", app=True)
        return marker

    def marker_sql(self):
        return f"SELECT COUNT(*) FROM tx_registry WHERE reason LIKE 'CDC5.{self.number}.%';"

    def logs(self, pattern, limit=18, since=None, service="connect"):
        stamp = since or self.started
        raw = self.dc("logs", "--no-color", "--timestamps", "--since", stamp, service, quiet=True)
        lines = [line[:540] for line in raw.splitlines() if re.search(pattern, line, re.I)
                 and not re.search(r"password|credentials|secret|identified by", line, re.I)]
        if len(lines) > limit:
            lines = lines[:limit//2] + ["[…]"] + lines[-limit//2:]
        self.log(f"$ docker compose logs --timestamps --since {stamp} {service} | {pattern}\n"
                 + ("\n".join(lines) or "(fără linii corespunzătoare)"))
        return raw

    def finish(self):
        self.make("wait-sync")
        self.make("verify")
        self.make("q0")
        self.make("orphans")
        self.make("status")
        self.logs(r"GET /connectors/(src-mariadb-two-clocks|sink-postgres-target)/status", 4)
        self.log(f"PASS 5.{self.number} | egalitate integrală, Q0, 11 relații și offseturi verificate")
