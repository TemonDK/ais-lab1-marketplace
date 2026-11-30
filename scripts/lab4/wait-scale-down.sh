#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
namespace="${LAB4_NAMESPACE:-lab4-environment}"
log=evidence/lab4/hpa-cooldown.log
: > "$log"
for _ in $(seq 1 54); do
  kubectl -n "$namespace" get hpa app-order-service --no-headers | tee -a "$log"
  replicas="$(kubectl -n "$namespace" get hpa app-order-service -o jsonpath='{.status.currentReplicas}')"
  if [[ "$replicas" == 2 ]]; then
    echo 'PASS: HPA returned to minimum 2 replicas' | tee -a "$log"
    exit 0
  fi
  sleep 10
done
echo 'FAIL: HPA did not scale down within 9 minutes' | tee -a "$log" >&2
exit 1
