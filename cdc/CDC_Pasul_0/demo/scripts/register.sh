#!/usr/bin/env bash
# Register (or replace) a Kafka Connect connector from a JSON file.
# Usage: scripts/register.sh connectors/mysql-source.json
set -euo pipefail
FILE="${1:?usage: register.sh <connector.json>}"
CONNECT="${CONNECT_URL:-http://localhost:8083}"
NAME=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['name'])" "$FILE")
CONFIG=$(python3 -c "import json,sys; print(json.dumps(json.load(open(sys.argv[1]))['config']))" "$FILE")
# PUT on /connectors/<name>/config creates or updates idempotently
curl -fsS -X PUT -H "Content-Type: application/json" \
     --data "$CONFIG" "$CONNECT/connectors/$NAME/config" > /dev/null
echo "registered $NAME"
sleep 2
curl -fsS "$CONNECT/connectors/$NAME/status" | python3 -m json.tool
