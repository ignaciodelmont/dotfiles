#!/usr/bin/env bash
# Resize the focused window: aerospace_resize.sh (width|height) (+N|-N)
# Tiled windows use AeroSpace's own resize. Floating windows, which AeroSpace
# can't resize, grow or shrink around their center through winctl.

set -u

dimension="$1"
amount="$2"
winctl="$HOME/.config/skhd/winctl"

layout=$(aerospace list-windows --focused --format '%{window-layout}' 2>/dev/null) || layout=""
if [ "$layout" = "floating" ]; then
  case "$dimension" in
    width) exec "$winctl" grow "$amount" 0 ;;
    height) exec "$winctl" grow 0 "$amount" ;;
  esac
fi

exec aerospace resize "$dimension" "$amount"
