#!/usr/bin/env bash
# Status of every connector and task; prints the first error trace if any.
set -euo pipefail
CONNECT="${CONNECT_URL:-http://localhost:8083}"
names=$(curl -fsS "$CONNECT/connectors" | python3 -c "import json,sys; print(' '.join(sorted(json.load(sys.stdin))))")
if [[ -z "$names" ]]; then echo "No connectors registered" >&2; exit 1; fi
for c in $names; do
  curl -fsS "$CONNECT/connectors/$c/status" | python3 -c '
import json,sys
s=json.load(sys.stdin)
print("{:32s} connector={}".format(s["name"], s["connector"]["state"]), end="")
for t in s["tasks"]:
    print("  task{}={}".format(t["id"], t["state"]), end="")
    if t["state"]=="FAILED": print("\n    " + (t.get("trace") or "No trace").splitlines()[0])
print()'
done
