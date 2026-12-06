#!/usr/bin/env bash
# Must run inside a private X/DBus session. Verify the Flutter first-frame window.
set -euo pipefail
log=$(mktemp)
"$1" >"$log" 2>&1 & app=$!
trap 'kill "$app" 2>/dev/null || :; wait "$app" 2>/dev/null || :; rm -f "$log"' EXIT
for ((i=0; i<90; i++)); do
  kill -0 "$app" || { cat "$log"; exit 1; }
  if xdotool search --onlyvisible --name '^Vesper$' >/dev/null 2>&1; then
    # Startup reads session credentials asynchronously after the first frame.
    sleep 3
    kill -0 "$app" || { cat "$log"; exit 1; }
    echo "Visible Vesper window: $1"; exit 0
  fi
  sleep .5
done
cat "$log"; exit 1
