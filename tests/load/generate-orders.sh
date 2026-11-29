#!/usr/bin/env bash
set -euo pipefail
base="${GATEWAY_URL:-http://localhost:8080}"
count="${LOAD_COUNT:-80}"
delay="${LOAD_DELAY:-0.15}"
for i in $(seq 1 "$count"); do
  body="$(mktemp)"
  code="$(curl -sS --max-time 15 -o "$body" -w '%{http_code}' \
    -H 'Content-Type: application/json' \
    -d '{"buyerId":"buyer-chaos","amountCents":12550}' "$base/api/orders" || true)"
  if [ "$code" = 201 ]; then
    id="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["orderId"])' "$body")"
    printf 'ORDER_ACCEPTED %s\n' "$id"
  else
    printf 'ORDER_FAILED HTTP %s %s\n' "$code" "$(cat "$body")" >&2
    rm -f "$body"
    exit 1
  fi
  rm -f "$body"
  sleep "$delay"
done
