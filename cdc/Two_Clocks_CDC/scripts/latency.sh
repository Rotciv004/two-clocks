#!/usr/bin/env bash
# Create the source probe only after the T38 comparison passed.
set -euo pipefail
verify=(docker compose --profile tools run --rm --no-deps -T verify)
"${verify[@]}" wait-sync --stage T38
docker compose exec -T mariadb sh -ec \
    'export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"; exec mariadb -uroot --batch two_clocks' <<'SQL'
CREATE TABLE IF NOT EXISTS latency_probe (
    id INT PRIMARY KEY,
    sent DATETIME(6) NOT NULL
) ENGINE=InnoDB;
GRANT SELECT, INSERT, DELETE ON two_clocks.latency_probe TO 'app'@'%';
SQL
"${verify[@]}" latency
