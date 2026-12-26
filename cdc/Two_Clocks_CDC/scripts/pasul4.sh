#!/usr/bin/env bash
# Resume only at known checkpoints. Never drop volumes or re-run a committed timeline.
set -euo pipefail

source_sql() {
    docker compose exec -T mariadb sh -ec \
        'export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"; exec mariadb -uroot -NB two_clocks' <<< "$1"
}

lab_make() {
    make --no-print-directory "$@"
}

stage=$(source_sql 'SELECT COUNT(*) FROM tx_registry')
case "$stage" in
    1|38) ;;
    *) echo "STOP | tx_registry are $stage tranzacții. Se păstrează starea pentru diagnostic." >&2; exit 1 ;;
esac
lab_make deps
connectors=$(curl -fsS --max-time 10 "${CONNECT_URL:-http://127.0.0.1:8083}/connectors" |
    python3 -c 'import json,sys; print(",".join(sorted(json.load(sys.stdin))))')
if [[ "$stage" == 1 && -z "$connectors" ]]; then
    lab_make check-t01 check-source check-target
    lab_make register
elif [[ "$connectors" != sink-postgres-target,src-mariadb-two-clocks ]]; then
    echo "STOP | set neașteptat de conectori [$connectors]. Verifică make status." >&2
    exit 1
fi

if [[ "$stage" == 1 ]]; then
    lab_make snapshot
    lab_make verify STAGE=T01
    lab_make replay FILE=timeline/03_timeline.sql
else
    echo "T38 există deja. Cronologia rămâne intactă."
fi
lab_make wait-sync STAGE=T38
lab_make verify STAGE=T38
lab_make q0 q6 orphans trace
if [[ $(source_sql "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='latency_probe'") == 0 ]]; then
    lab_make latency
elif [[ $(source_sql "SELECT COUNT(*) FROM latency_probe") != 0 ]]; then
    echo "STOP | Sonda conține date dintr-o rulare anterioară. Se păstrează probele." >&2
    exit 1
else
    echo "Sonda există și este goală. Pentru o măsurare nouă folosește make latency."
fi
lab_make wait-sync STAGE=T38
lab_make verify STAGE=T38
lab_make status topics
echo "PASS PASUL 4 | T38 sincronizat"
