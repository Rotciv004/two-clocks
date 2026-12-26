#!/usr/bin/env bash
# Rulează doar exemplul ward_head. Nu șterge date și nu repetă tranzacțiile.
set -euo pipefail
run_make() { make --no-print-directory "$@"; }
counts='SELECT (SELECT count(*) FROM tx_registry), (SELECT count(*) FROM ward), (SELECT count(*) FROM ward_head_version);'

wait_for_replica() {
    local expected="$1" status actual
    for _ in {1..60}; do
        status=$(scripts/status.sh)
        if [[ "$status" == *FAILED* ]]; then
            echo "$status" >&2
            return 1
        fi
        actual=$(docker compose exec -T postgres psql -U postgres -d target -Atc "$counts")
        if [[ "$actual" == "$expected" ]] &&
           grep -Eq '^src-mysql-university +connector=RUNNING +task0=RUNNING$' <<<"$status" &&
           grep -Eq '^sink-postgres-target +connector=RUNNING +task0=RUNNING$' <<<"$status"; then
            echo "$status"
            echo "PostgreSQL (tx_registry | ward | ward_head_version) = $actual"
            return 0
        fi
        sleep 2
    done
    printf 'Timeout. Așteptat %s, obținut %s\n%s\n' "$expected" "$actual" "$status" >&2
    return 1
}

run_make up
source_counts=$(docker compose exec -T mysql mysql -uapp -papp university -BN -e "$counts" | tr '\t' '|')
case "$source_counts" in
    '1|1|1')
        run_make register-mysql2pg
        wait_for_replica '1|1|1'
        run_make topics
        run_make verify
        run_make replay FILE=examples/ward_head/timeline.sql
        ;;
    '3|1|5')
        echo 'Cronologia este deja aplicată. Verific doar rezultatele.'
        run_make topics
        ;;
    *)
        echo "Stare MySQL neașteptată ($source_counts). Nu reiau cronologia." >&2
        exit 1
        ;;
esac
wait_for_replica '3|1|5'
run_make status
answers=$(run_make three-answers)
echo "$answers"
if [[ $(awk '$1 == "known" { print $NF }' <<<"$answers" | paste -sd, -) != Rusu,Pop,Rusu,Rusu,Pop,Rusu ]]; then
    echo 'Rezultatele celor trei perspective nu corespund exemplului.' >&2
    exit 1
fi
run_make verify
MAX_MESSAGES=3 timeout 60 scripts/consume.sh a1.university.ward_head_version
