#!/usr/bin/env bash
set -euo pipefail
docker compose exec -T kafka /kafka/bin/kafka-topics.sh --bootstrap-server kafka:9092 --list
