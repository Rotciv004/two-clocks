#!/usr/bin/env bash
# Din rădăcina copiei de predare, în Bash, înaintea filmării: source scripts/filmare.sh
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    echo "Folosește source scripts/filmare.sh în terminalul pentru filmare." >&2
    exit 1
fi
if [[ ! -f docker-compose.yml || ! -f scripts/filmare.sh || ! -f connectors/source.json ]]; then
    echo "Deschide directorul proiectului înainte de activare." >&2
    return 1
fi
export COMPOSE_FILE="$PWD/docker-compose.yml"
export COMPOSE_PROJECT_NAME=two-clocks-cdc-filmare
export TWO_CLOCKS_CONNECT_PORT=18083
export CONNECT_URL=http://127.0.0.1:18083
printf 'Proiect de filmare | %s | %s\n' "$COMPOSE_PROJECT_NAME" "$CONNECT_URL"
