#!/usr/bin/env bash
set -euo pipefail
bootstrap="kafka-1:29092,kafka-2:29092,kafka-3:29092"
kafka-topics --bootstrap-server "$bootstrap" --create --if-not-exists \
  --topic order-created --partitions 1 --replication-factor 3 \
  --config min.insync.replicas=2
kafka-topics --bootstrap-server "$bootstrap" --describe --topic order-created
