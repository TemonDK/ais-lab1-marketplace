#!/usr/bin/env bash
set -euo pipefail
namespace="${LAB4_NAMESPACE:-lab4-environment}"
port="${INGRESS_PORT:-8088}"
base="http://127.0.0.1:$port"
host="${LAB4_HOST:-api.local}"
for endpoint in /api/v1/actuator/health /api/v1/payments/stats; do
  ready=0
  for _ in $(seq 1 36); do
    code="$(curl -s -o /dev/null -w '%{http_code}' -H "Host: $host" "$base$endpoint" || true)"
    if [[ "$code" == 200 ]]; then ready=1; break; fi
    sleep 5
  done
  [[ "$ready" == 1 ]] || { echo "Ingress $endpoint: HTTP $code (expected 200)" >&2; exit 1; }
  echo "Ingress $endpoint: HTTP 200"
done
kubectl -n "$namespace" wait --for=condition=Ready pod --all --timeout=300s
pods="$(kubectl -n "$namespace" get pods --no-headers)"
printf '%s\n' "$pods"
if ! printf '%s\n' "$pods" | awk '$3 != "Running" {bad=1} END {exit bad}'; then
  echo "At least one pod is not Running" >&2; exit 1
fi
kubectl -n "$namespace" get hpa,pdb
printf 'PASS: all pods Running/Ready; both Ingress routes returned 200; namespace=%s\n' "$namespace"
