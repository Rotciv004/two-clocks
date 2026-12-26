#!/usr/bin/env bash
# Register (or replace) a Kafka Connect connector from a JSON file.
# Usage: scripts/register.sh connectors/source.json
set -euo pipefail
FILE="${1:?usage: register.sh <connector.json>}"
CONNECT="${CONNECT_URL:-http://127.0.0.1:8083}"
NAME=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['name'])" "$FILE")
# Keep the config and credentials off the command line.
python3 -c "import json,sys; print(json.dumps(json.load(open(sys.argv[1]))['config']))" "$FILE" |
    curl -fsS --max-time 90 -X PUT -H "Content-Type: application/json" \
         --data-binary @- "$CONNECT/connectors/$NAME/config" > /dev/null
echo "registered $NAME"
sleep 2
curl -fsS --max-time 15 "$CONNECT/connectors/$NAME/status" | python3 -m json.tool
