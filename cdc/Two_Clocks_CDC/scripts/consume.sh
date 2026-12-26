#!/usr/bin/env bash
# Print the change events of one topic from the beginning.
# Usage: MAX_MESSAGES=1 ./scripts/laborator scripts/consume.sh a1.two_clocks.contract_version
set -euo pipefail
TOPIC="${1:?topic}"
docker compose exec -T kafka /kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka:9092 --topic "$TOPIC" --from-beginning \
  --formatter-property print.key=true --formatter-property key.separator=' => ' \
  ${MAX_MESSAGES:+--max-messages $MAX_MESSAGES} ${IDLE_TIMEOUT_MS:+--timeout-ms $IDLE_TIMEOUT_MS}
