#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p evidence/lab3
failed_broker=''
load_pid=''
cleanup() {
  if [ -n "$load_pid" ]; then kill "$load_pid" 2>/dev/null || true; fi
  if [ -n "$failed_broker" ]; then docker compose up -d "$failed_broker" >/dev/null 2>&1 || true; fi
}
trap cleanup EXIT
payment_count() {
  curl -fsS --max-time 10 http://localhost:8080/api/payments/stats |
    python3 -c 'import json,sys;print(json.load(sys.stdin)["recordedPayments"])'
}
echo 'BEFORE CHAOS'
bash scripts/lab3/verify-cluster.sh 3
bash scripts/lab3/capture-ui.sh cluster-before
bash scripts/lab3/capture-ui.sh schema-backward schemas
before="$(payment_count)"
echo "PAYMENTS_BEFORE=$before"
bash tests/load/generate-orders.sh > evidence/lab3/load.log 2>&1 & load_pid="$!"
sleep 4
leader="$(docker compose exec -T kafka-1 kafka-topics --bootstrap-server kafka-1:29092 \
  --describe --topic order-created | sed -n 's/.*Partition: 0.*Leader: \([0-9]\).*/\1/p' | head -n 1)"
case "$leader" in 1|2|3) ;; *) echo 'Leader not determined' >&2; exit 1;; esac
failed_broker="kafka-$leader"
echo "KILL_LEADER=$failed_broker (SIGKILL) while load is still active"
docker compose kill -s SIGKILL "$failed_broker"
for n in $(seq 1 45); do
  if bash scripts/lab3/verify-cluster.sh 2 > evidence/lab3/after-failure.log 2>&1; then break; fi
  sleep 2
done
bash scripts/lab3/verify-cluster.sh 2 | tee evidence/lab3/after-failure.log
bash scripts/lab3/capture-ui.sh leader-failed
wait "$load_pid"; load_pid=''
accepted="$(grep -c '^ORDER_ACCEPTED ' evidence/lab3/load.log)"
echo "LOAD_ACCEPTED=$accepted"
test "$accepted" -eq "${LOAD_COUNT:-80}"
docker compose up -d "$failed_broker"
failed_broker=''
for n in $(seq 1 45); do
  if bash scripts/lab3/verify-cluster.sh 3 > evidence/lab3/recovered.log 2>&1; then break; fi
  sleep 2
done
bash scripts/lab3/verify-cluster.sh 3 | tee evidence/lab3/recovered.log
bash scripts/lab3/capture-ui.sh cluster-recovered
expected="$((before + accepted))"
for n in $(seq 1 60); do
  current="$(payment_count || echo -1)"
  if [ "$current" -eq "$expected" ]; then break; fi
  sleep 2
done
test "$(payment_count)" -eq "$expected"
echo "CHAOS_OK accepted=$accepted recorded=$expected (no accepted order lost)"
docker compose logs --no-color order-service payment-service > evidence/lab3/processing.log
bash scripts/lab3/replay.sh
bash scripts/lab3/capture-ui.sh after-replay
docker compose ps > evidence/lab3/docker-compose-ps.log
