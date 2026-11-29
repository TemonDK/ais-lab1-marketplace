#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p evidence/lab3
xvfb-run -a -s '-screen 0 1600x1000x24' bash -c '
  xterm -hold -title "Payment Service: replay" -fa "DejaVu Sans Mono" -fs 12 \
    -geometry 130x42+20+20 -bg "#101820" -fg white \
    -e bash scripts/lab3/replay-terminal-view.sh &
  terminal_pid=$!
  sleep 3
  kill -0 "$terminal_pid"
  import -window root evidence/lab3/replay-terminal.png
  kill "$terminal_pid" 2>/dev/null || true
'
file evidence/lab3/replay-terminal.png
