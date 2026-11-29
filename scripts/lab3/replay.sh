#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p evidence/lab3
before="$(curl -fsS http://localhost:8080/api/payments/stats | python3 -c 'import json,sys;print(json.load(sys.stdin)["recordedPayments"])')"
echo "REPLAY_BEFORE=$before"
docker compose stop payment-service
reset_ok=0
for n in $(seq 1 25); do
  if docker compose exec -T kafka-1 kafka-consumer-groups \
      --bootstrap-server kafka-1:29092 --group payment-group \
      --topic order-created --reset-offsets --to-earliest --execute \
      > evidence/lab3/offset-reset.log 2>&1; then reset_ok=1; break; fi
  sleep 2
done
cat evidence/lab3/offset-reset.log
if [ "$reset_ok" != 1 ]; then docker compose up -d payment-service; exit 1; fi
grep -q 'order-created' evidence/lab3/offset-reset.log
docker compose up -d payment-service
for n in $(seq 1 60); do
  docker compose logs --no-color payment-service > evidence/lab3/replay.log
  if grep -q 'REPLAY_SKIP' evidence/lab3/replay.log; then break; fi
  sleep 2
done
grep -q 'REPLAY_SKIP' evidence/lab3/replay.log
after="$(curl -fsS http://localhost:8080/api/payments/stats | python3 -c 'import json,sys;print(json.load(sys.stdin)["recordedPayments"])')"
test "$after" -eq "$before"
echo "REPLAY_OK records_before=$before records_after=$after duplicates_skipped=$(grep -c 'REPLAY_SKIP' evidence/lab3/replay.log)"
