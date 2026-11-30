#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
for bin in k3d kubectl helm docker curl; do
  command -v "$bin" >/dev/null || { echo "Missing $bin" >&2; exit 1; }
done
cluster="${LAB4_CLUSTER:-lab4}"
namespace="${LAB4_NAMESPACE:-lab4-environment}"
if ! k3d cluster list -o json | grep -Eq "\"name\"[[:space:]]*:[[:space:]]*\"$cluster\""; then
  k3d cluster create "$cluster" --servers 1 --port "${INGRESS_PORT:-8088}:80@loadbalancer" --wait
fi
kubectl config use-context "k3d-$cluster"
docker build -f src/order-service/Dockerfile -t lab4/order-service:1.0.0 .
docker build -f src/payment-service/Dockerfile -t lab4/payment-service:1.0.0 .
k3d image import lab4/order-service:1.0.0 lab4/payment-service:1.0.0 -c "$cluster"
helm dependency update helm/microservices-app
helm lint helm/microservices-app -f "helm/microservices-app/values-${LAB4_PROFILE:-prod}.yaml"
helm upgrade --install app helm/microservices-app -n "$namespace" --create-namespace \
  -f "helm/microservices-app/values-${LAB4_PROFILE:-prod}.yaml" --wait --timeout 15m
./verify.sh
