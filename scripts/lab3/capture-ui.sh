#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
name="${1:?Screenshot name required}"
page="${2:-all-topics/order-created}"
case "$name" in *[!a-z0-9-]*|'') exit 2;; esac
mkdir -p evidence/lab3
browser="$(command -v google-chrome || command -v chromium)"
timeout 35 "$browser" --headless --no-sandbox --disable-dev-shm-usage \
  --disable-gpu --hide-scrollbars --window-size=1600,1000 \
  --virtual-time-budget=9000 \
  --screenshot="$(pwd)/evidence/lab3/$name.png" \
  "http://localhost:8085/ui/clusters/marketplace/$page" >/dev/null 2>&1
file "evidence/lab3/$name.png"
