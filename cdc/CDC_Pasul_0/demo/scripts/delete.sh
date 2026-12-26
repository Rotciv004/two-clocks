#!/usr/bin/env bash
# Delete a connector by name. Usage: scripts/delete.sh sink-postgres-target
set -euo pipefail
CONNECT="${CONNECT_URL:-http://localhost:8083}"
curl -fsS -X DELETE "$CONNECT/connectors/${1:?name}" && echo "deleted $1"
