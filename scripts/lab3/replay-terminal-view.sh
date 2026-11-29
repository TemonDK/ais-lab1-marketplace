#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
printf '$ docker compose logs payment-service | grep REPLAY_SKIP | head\n'
grep -m 12 'REPLAY_SKIP' evidence/lab3/replay.log
printf '\n$ grep REPLAY_OK evidence/lab3/chaos-replay.log\n'
grep 'REPLAY_OK' evidence/lab3/chaos-replay.log
printf '\n$ curl -fsS http://localhost:8080/api/payments/stats\n'
curl -fsS http://localhost:8080/api/payments/stats
printf '\n'
