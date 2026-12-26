# Convenience targets. Everything here is a thin wrapper over docker compose and curl.
SHELL := /bin/bash
.DEFAULT_GOAL := up
FILE ?= examples/ward_head/timeline.sql

.PHONY: up down reset logs status topics register-mysql2pg register-pg2mysql register-changelog replay verify three-answers tools demo

demo:          ## run the ward-head demo or check the already replayed timeline
	bash scripts/demo.sh

up:            ## start MySQL, PostgreSQL, Kafka, Connect and wait until Connect is healthy
	docker compose up -d
	@echo "waiting for Kafka Connect ..."; for i in {1..70}; do \
	    if curl -fs --max-time 3 http://127.0.0.1:8083/connectors >/dev/null; then echo ready; exit 0; fi; \
	    sleep 3; \
	done; docker compose ps -a; echo "Kafka Connect timeout" >&2; exit 1

down:          ## stop everything, keep data volumes
	docker compose down

reset:         ## stop everything and DELETE all data (fresh start)
	docker compose down -v

logs:          ## follow Connect logs
	docker compose logs -f connect

status:        ## connector and task status
	scripts/status.sh

topics:        ## list Kafka topics
	scripts/topics.sh

register-mysql2pg:   ## MySQL source -> PostgreSQL sink (default direction)
	scripts/register.sh connectors/mysql-source.json
	scripts/register.sh connectors/postgres-sink.json

register-changelog:  ## optional: append-only change log tables in PostgreSQL (*_changelog)
	scripts/register.sh connectors/postgres-sink-changelog.json

register-pg2mysql:   ## reverse direction: PostgreSQL source -> MySQL sink
	scripts/register.sh connectors/postgres-source.json
	scripts/register.sh connectors/mysql-sink.json

replay:        ## replay a timeline against the MySQL source: make replay FILE=path/03_timeline.sql
	scripts/replay.sh $(FILE)

verify:        ## compare every table: counts + row hashes (MySQL vs PostgreSQL)
	docker compose --profile tools run --rm verify

three-answers: ## run the three-answers query on both engines
	@echo "--- MySQL (source)"; docker compose exec -T mysql mysql -uapp -papp university < examples/ward_head/three-answers.sql
	@echo "--- PostgreSQL (target)"; docker compose exec -T postgres psql -U postgres -d target -f - < examples/ward_head/three-answers.sql

tools:         ## start Adminer on http://localhost:8080
	docker compose --profile tools up -d adminer

help:
	@grep -E '^[a-z0-9-]+:.*##' $(MAKEFILE_LIST) | sed 's/:.*##/\t/' | column -t -s $$'\t'
