#!/usr/bin/env bash
# Print the change events of one topic from the beginning.
# Usage: scripts/consume.sh a1.university.ward_head_version
set -euo pipefail
TOPIC="${1:?topic}"
docker compose exec -T kafka /kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka:9092 --topic "$TOPIC" --from-beginning \
  --formatter-property print.key=true --formatter-property key.separator=' => ' ${MAX_MESSAGES:+--max-messages $MAX_MESSAGES}
