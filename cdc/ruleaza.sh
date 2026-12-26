#!/usr/bin/env bash
# Rulare locală pe laptopul S2. Nu trimite fișiere și nu resetează volumele.
set -euo pipefail
cd "$(dirname -- "$0")"
case "${1:-}" in
    demo|proiect|4|5|6) etapa=$1 ;;
    *) echo "Utilizare: bash ruleaza.sh demo|proiect|4|5|6" >&2; exit 2 ;;
esac
mkdir -p Rezultate_S2
if [[ ! -e Rezultate_S2/NOTITE_S2.md ]]; then
    cp NOTITE_S2.md Rezultate_S2/NOTITE_S2.md
fi
jurnal="$PWD/Rezultate_S2/$(date -u +%Y%m%dT%H%M%SZ)-$etapa-$$.txt"
echo "Jurnal | $jurnal"
unset COMPOSE_FILE COMPOSE_PROFILES CONNECT_URL COMPOSE_PROJECT_NAME TWO_CLOCKS_CONNECT_PORT STAGE
(
    printf 'S2 | %s | %s\n' "$etapa" "$(date -u +%FT%TZ)"
    for instrument in make curl python3; do
        command -v "$instrument" >/dev/null || { echo "Lipsește $instrument" >&2; exit 1; }
    done
    python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3,9) else "Este necesar Python 3.9+")'
    if [[ $etapa == demo ]]; then
        cd CDC_Pasul_0
        command -v timeout >/dev/null || { echo "Lipsește timeout" >&2; exit 1; }
        chmod +x laborator demo/scripts/*.sh
        export COMPOSE_PROJECT_NAME=cabd-demo-s2
        export CONNECT_URL=http://127.0.0.1:8083
        ./laborator make demo
        ./laborator make down
    else
        cd Two_Clocks_CDC
        chmod +x scripts/laborator scripts/*.sh
        if [[ $etapa == proiect ]]; then
            export COMPOSE_PROJECT_NAME=two-clocks-cdc-s2
            export TWO_CLOCKS_CONNECT_PORT=18083
            export CONNECT_URL=http://127.0.0.1:18083
            make pasul4
            make q6-mariadb
            make q6-postgres
            make down
        else
            make pasul5 TEST="$etapa"
        fi
    fi
    printf 'PASS S2 | %s | %s\n' "$etapa" "$(date -u +%FT%TZ)"
) 2>&1 | tee "$jurnal"
