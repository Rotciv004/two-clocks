#!/usr/bin/env bash
# Replay a timeline file against the MySQL source while Debezium is capturing.
# Usage: scripts/replay.sh path/to/03_timeline.sql
set -euo pipefail
FILE="${1:?usage: replay.sh <timeline.sql>}"
docker compose exec -T mysql mysql -uapp -papp university < "$FILE"
echo "replayed $FILE"
