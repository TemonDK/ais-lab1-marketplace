#!/usr/bin/env bash
# Run inside xvfb-run after make deploy; a screenshot is captured from live terminals.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p evidence/lab4
namespace="${LAB4_NAMESPACE:-lab4-environment}"
: > evidence/lab4/hpa-watch.log
: > evidence/lab4/k6-load.log
xterm -title 'k6 load through Ingress' -fa 'DejaVu Sans Mono' -fs 12 -geometry 97x42+5+5 \
  -e bash -lc 'tail -n +1 -f evidence/lab4/k6-load.log' &
xterm -title 'kubectl get hpa --watch' -fa 'DejaVu Sans Mono' -fs 12 -geometry 97x42+850+5 \
  -e bash -lc "kubectl -n $namespace get hpa --watch | tee evidence/lab4/hpa-watch.log" &
sleep 4
# host networking reaches k3d's published Ingress port on the runner
(docker run --rm --network host -v "$PWD/tests/load:/scripts:ro" grafana/k6:0.54.0 run /scripts/lab4.js \
  > evidence/lab4/k6-load.log 2>&1) &
load_pid=$!
chaos_done=0
captured=0
for second in $(seq 1 210); do
  if (( second % 10 == 0 )); then
    kubectl -n "$namespace" get hpa >> evidence/lab4/hpa-poll.log
    kubectl -n "$namespace" top pods >> evidence/lab4/top-pods.log 2>&1 || true
    replicas="$(kubectl -n "$namespace" get hpa app-order-service -o jsonpath='{.status.currentReplicas}')"
    if [[ "$replicas" =~ ^[0-9]+$ ]] && (( replicas > 2 && captured == 0 )); then
      sleep 3
      import -display localhost:99 -window root evidence/lab4/hpa-load.png 2>/dev/null || import -window root evidence/lab4/hpa-load.png
      captured=1
    fi
  fi
  if (( second == 95 && chaos_done == 0 )); then
    pod="$(kubectl -n "$namespace" get pods -l app=order-service -o jsonpath='{.items[0].metadata.name}')"
    echo "$(date -u +%FT%TZ) deleting $pod while k6 is running" | tee evidence/lab4/chaos.log
    kubectl -n "$namespace" delete pod "$pod" --wait=false | tee -a evidence/lab4/chaos.log
    chaos_done=1
  fi
  if ! kill -0 "$load_pid" 2>/dev/null; then break; fi
  sleep 1
done
wait "$load_pid"
[[ "$captured" == 1 ]] || { echo 'HPA did not scale beyond two replicas' >&2; exit 1; }
[[ "$chaos_done" == 1 ]] || { echo 'Pod was not removed during load' >&2; exit 1; }
./verify.sh | tee evidence/lab4/verify.log
kubectl -n "$namespace" get hpa -o wide | tee -a evidence/lab4/hpa-poll.log
bash scripts/lab4/logs.sh > evidence/lab4/payment-logs.log
