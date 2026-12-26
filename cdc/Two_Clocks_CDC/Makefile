SHELL := /bin/bash
.DEFAULT_GOAL := up
COMPOSE := ./scripts/laborator docker compose
VERIFY := $(COMPOSE) --profile tools run --rm --no-deps -T verify
FILE ?= timeline/03_timeline.sql

.PHONY: up source-up pasul1 check-t01 pasul2 check-source pasul3 check-target ps down reset

up:
	$(COMPOSE) up -d --wait --wait-timeout 240

source-up:
	$(COMPOSE) up -d --wait --wait-timeout 150 mariadb

pasul1: source-up
	@$(MAKE) --no-print-directory check-t01

check-t01:
	@./scripts/laborator python3 scripts/checks/verify_t01.py

pasul2: up
	@$(MAKE) --no-print-directory check-t01
	@$(MAKE) --no-print-directory check-source

check-source:
	@./scripts/laborator python3 -B scripts/checks/verify_source.py

pasul3: pasul2
	@$(MAKE) --no-print-directory check-target

check-target:
	@./scripts/laborator python3 -B scripts/checks/verify_target.py

.PHONY: register status topics deps verify wait-sync snapshot replay q0 q6 orphans trace latency pasul4

register:
	./scripts/laborator scripts/register.sh connectors/source.json
	./scripts/laborator scripts/register.sh connectors/sink.json

status:
	@./scripts/laborator scripts/status.sh

topics:
	@./scripts/laborator scripts/topics.sh

deps verify wait-sync snapshot q0 orphans trace:
	@$(VERIFY) $@ $(if $(STAGE),--stage "$(STAGE)")

q6:
	@set -o pipefail; $(COMPOSE) exec -T mariadb sh -ec \
	    'export MYSQL_PWD="$$MARIADB_ROOT_PASSWORD"; exec mariadb -uroot -NB --raw --skip-reconnect two_clocks' \
	    < scripts/checks/q6_reference.sql | $(VERIFY) q6

.PHONY: q6-mariadb q6-postgres
q6-mariadb:
	@echo "MariaDB | CL01 | valid_at=2026-03-02 | UTC"
	@$(COMPOSE) exec -T mariadb sh -ec \
	    'export MYSQL_PWD="$$MARIADB_ROOT_PASSWORD"; exec mariadb -uroot --table --skip-reconnect two_clocks' \
	    < scripts/checks/q6_demo.sql

q6-postgres:
	@echo "PostgreSQL | CL01 | valid_at=2026-03-02 | UTC"
	@$(COMPOSE) exec -T postgres psql -X -U postgres -d target -v ON_ERROR_STOP=1 \
	    < scripts/checks/q6_demo.sql

replay:
	@./scripts/laborator scripts/replay.sh "$(FILE)"

latency:
	@./scripts/laborator scripts/latency.sh

pasul4: up
	@./scripts/laborator scripts/pasul4.sh

.PHONY: pasul5
TEST ?= all
pasul5:
	@./scripts/laborator python3 -B scripts/pasul5.py "$(TEST)"

ps:
	$(COMPOSE) ps -a

down:
	$(COMPOSE) down

# Only the main lab or the explicitly selected filming lab may be reset.
reset:
	@set -o pipefail; $(COMPOSE) --profile tools config --format json | python3 -B scripts/checks/reset_guard.py
	$(COMPOSE) --profile tools down --volumes
