#!/usr/bin/env bash
set -euo pipefail
kubectl logs -n "${LAB4_NAMESPACE:-lab4-environment}" -l app=payment-service --all-containers=true --max-log-requests=10 --tail=50 --prefix=true
