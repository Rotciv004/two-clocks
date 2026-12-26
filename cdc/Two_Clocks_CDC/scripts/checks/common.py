"""CLI and Kafka Connect helpers shared by the laboratory checks."""

import json
import subprocess


def require(condition, reason):
    if not condition:
        raise SystemExit("FAIL CDC: " + reason)


def run(args, stdin=""):
    # Send credentials via stdin only. Never copy a complete REST response,
    # client password or authentication hash into the evidence.
    result = subprocess.run(args, input=stdin, encoding="utf-8", capture_output=True,
                            timeout=60, check=False)
    if result.returncode:
        reason = result.stderr.strip().splitlines()
        require(False, reason[-1] if reason else f"{args[0]}: exit {result.returncode}")
    return result.stdout


def connect(path, body=None):
    cmd = ["docker", "compose", "exec", "-T", "connect", "curl", "-fsS", "--max-time", "45"]
    if body is not None:
        cmd += ["-X", "PUT", "-H", "Content-Type: application/json", "--data-binary", "@-"]
    cmd += ["http://127.0.0.1:8083/" + path]
    return json.loads(run(cmd, json.dumps(body) if body is not None else ""))
