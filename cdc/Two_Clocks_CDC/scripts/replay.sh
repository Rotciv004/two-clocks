#!/usr/bin/env bash
# The A1 clock and writes must stay in the same client session.
set -euo pipefail
file="${1:?usage: replay.sh timeline/03_timeline.sql}"
test -s "$file" || { echo "Fișier SQL absent sau gol: $file" >&2; exit 1; }
if [[ "$file" -ef timeline/03_timeline.sql ]]; then
    count=$(docker compose exec -T mariadb sh -ec \
        'export MYSQL_PWD=app; exec mariadb -uapp -N -B two_clocks -e "SELECT COUNT(*) FROM tx_registry"')
    if [[ "$count" != 1 ]]; then
        echo "STOP | tx_registry are $count tranzacții. Redarea integrală cere T01." >&2
        exit 1
    fi
    docker compose --profile tools run --rm --no-deps -T verify snapshot
fi
printf 'Replay | %s | o sesiune MariaDB | %s\n' "$file" "$(date -u +%FT%TZ)"
docker compose exec -T mariadb sh -ec \
    'export MYSQL_PWD=app; exec mariadb --skip-reconnect --default-character-set=utf8mb4 \
        --batch --skip-column-names --unbuffered -uapp two_clocks' < "$file"
printf 'Replay finalizat | %s\n' "$(date -u +%FT%TZ)"
