"""Validate the resolved Compose resources before make reset. Never print secrets."""
import json
import os
import sys


def require(ok):
    if not ok:
        raise SystemExit("STOP | Configurație neașteptată pentru reset. Volumele rămân intacte.")


def check(cfg, env):
    main, filming = "two-clocks-cdc", "two-clocks-cdc-filmare"
    project = cfg["name"]
    require(project in (main, filming))
    require((env.get("COMPOSE_PROJECT_NAME") or main) == project)
    if project == filming:
        require(env.get("CONNECT_URL") == "http://127.0.0.1:18083")
        require(env.get("TWO_CLOCKS_CONNECT_PORT") == "18083")
    else:
        require(env.get("CONNECT_URL", "") in ("", "http://127.0.0.1:8083"))
        require(env.get("TWO_CLOCKS_CONNECT_PORT", "8083") == "8083")
    require(set(cfg["volumes"]) == {"mariadb-data", "pg-data", "kafka-data", "verify-deps"})
    for group in ("volumes", "networks"):
        for key, spec in cfg[group].items():
            require(not spec.get("external") and spec["name"] == f"{project}_{key}")
    print(f"Reset | {project} | doar volumele acestui proiect")


if __name__ == "__main__":
    check(json.load(sys.stdin), os.environ)
