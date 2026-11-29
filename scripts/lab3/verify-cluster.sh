#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
expected="${1:-3}"
case "$expected" in 2|3) ;; *) echo 'Expected ISR count must be 2 or 3' >&2; exit 2;; esac
broker=''
for node in kafka-1 kafka-2 kafka-3; do
  if docker compose ps --status running --services | grep -qx "$node"; then broker="$node"; break; fi
done
test -n "$broker"
description="$(docker compose exec -T "$broker" kafka-topics \
  --bootstrap-server kafka-1:29092,kafka-2:29092,kafka-3:29092 \
  --describe --topic order-created)"
printf '%s\n' "$description"
python3 - "$expected" "$description" <<'PY'
import re,sys
expected=int(sys.argv[1]);text=sys.argv[2]
line=next((l for l in text.splitlines() if 'Partition:' in l and 'Leader:' in l),None)
if not line: raise SystemExit('No topic partition found')
replicas=re.search(r'Replicas:\s*([0-9,]+)',line)
isr=re.search(r'Isr:\s*([0-9,]+)',line)
leader=re.search(r'Leader:\s*(\d+)',line)
if not (replicas and isr and leader): raise SystemExit('Topic description incomplete')
nodes=lambda m:set(m.group(1).split(','))
assert nodes(replicas)=={'1','2','3'},f'Wrong replication: {replicas.group(1)}'
assert len(nodes(isr))==expected,f'Expected {expected} ISR, got {isr.group(1)}'
assert leader.group(1) in nodes(isr),'Leader is outside ISR'
assert 'min.insync.replicas=2' in text,f'Missing min.insync.replicas=2: {text}'
print(f'CLUSTER_OK RF=3 minISR=2 currentISR={expected} leader={leader.group(1)}')
PY
python3 - <<'PY'
import json,urllib.request
url='http://localhost:8081'
read=lambda path:json.load(urllib.request.urlopen(url+path,timeout=10))
schema=read('/subjects/order-created-value/versions/latest')
compat=read('/config/order-created-value')
assert schema.get('schemaType','AVRO')=='AVRO',schema
assert compat['compatibilityLevel']=='BACKWARD',compat
print(f"SCHEMA_OK subject=order-created-value id={schema['id']} compatibility=BACKWARD")
PY
ui_ready=0
for attempt in $(seq 1 30); do
  if curl -fsSL --max-time 10 http://localhost:8085/ -o /dev/null 2>/dev/null && \
     curl -fsSL --max-time 10 http://localhost:8085/api/clusters/marketplace/topics/order-created \
       -o /dev/null 2>/dev/null; then
    ui_ready=1
    break
  fi
  sleep 2
done
test "$ui_ready" -eq 1
echo 'KAFKA_UI_OK http://localhost:8085/'
