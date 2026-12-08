#!/usr/bin/env bash
# Float the focused window (if it is tiled) and center it on its monitor as a
# square whose side is FRACTION of the monitor's usable height (default 0.6).

set -u

fraction="${1:-0.6}"
winctl="$HOME/.config/skhd/winctl"

layout=$(aerospace list-windows --focused --format '%{window-layout}' 2>/dev/null) || layout=""
if [ "$layout" != "floating" ]; then
  aerospace layout floating || exit 0
fi

exec "$winctl" center "$fraction"
