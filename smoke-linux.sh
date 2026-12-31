#!/usr/bin/env bash
set -euo pipefail
[[ "$(id -u)" != 0 ]]
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache" XDG_DATA_HOME="$tmp/data"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
"$@" > "$tmp/windy.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; cat "$tmp/windy.log"; rm -rf "$tmp"' EXIT
for i in {1..30}; do
  kill -0 "$pid"
  if xdotool search --onlyvisible --name '^Welcome to Windy$' >/dev/null 2>&1; then
    echo 'Profile chooser opened successfully.'
    # Find actual Chromium renderer processes with seccomp filtering.
    for p in $(pgrep -u "$(id -u)" -f -- '--type=renderer' || true); do
      if grep -q '^Seccomp:[[:space:]]*2$' "/proc/$p/status" 2>/dev/null && grep -zq -- 'Windy' "/proc/$p/cmdline" 2>/dev/null; then
        echo 'Windy renderer has seccomp filtering enabled.'
        exit 0
      fi
    done
  fi
  sleep 1
done
echo 'Profile chooser or sandbox verification failed.' >&2
exit 1
