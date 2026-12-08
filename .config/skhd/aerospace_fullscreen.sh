#!/usr/bin/env bash
# Toggle AeroSpace fullscreen on the focused window, remembering the frame of a
# floating window so that a second press puts it back where it was.
#
# AeroSpace re-tiles tiled windows by itself, but for a floating window
# `fullscreen` only resizes it: no fullscreen state is kept (%{window-is-fullscreen}
# stays false) and the old frame is lost. So we keep the state here: the frame
# before going fullscreen and the frame right after. A later press restores the
# old frame only while the window still sits at the fullscreen frame; if it was
# moved or resized since, the press goes fullscreen again.

set -u

state_dir="${TMPDIR:-/tmp}/aerospace-fullscreen"

# Needs %{window-layout}; on AeroSpace versions without it this fails and we
# fall back to the plain toggle.
info=$(aerospace list-windows --focused --format '%{window-id}|%{window-layout}' 2>/dev/null) || info=""
IFS='|' read -r wid layout <<<"$info"

if [ -z "${wid:-}" ] || [ "${layout:-}" != "floating" ]; then
  exec aerospace fullscreen
fi

# The focused window's frame, "x, y, w, h", via winctl (Accessibility)
winctl="$HOME/.config/skhd/winctl"
frame() { "$winctl" frame 2>/dev/null; }

state="$state_dir/$wid"
cur=$(frame) || cur=""
[ -z "$cur" ] && exec aerospace fullscreen on

if [ -r "$state" ]; then
  { read -r saved; read -r full; } <"$state"
  if [ "$cur" = "$full" ] && [ -n "$saved" ]; then
    rm -f "$state"
    IFS=', ' read -r x y w h <<<"$saved"
    "$winctl" set "$x" "$y" "$w" "$h" >/dev/null 2>&1
    exit 0
  fi
fi

aerospace fullscreen on

# Wait for the resize to land, then record the fullscreen frame
full=$cur
for _ in 1 2 3 4 5 6 7 8 9 10; do
  full=$(frame) || full=$cur
  [ "$full" != "$cur" ] && break
  /bin/sleep 0.05
done

mkdir -p "$state_dir"
if [ "$full" != "$cur" ]; then
  printf '%s\n%s\n' "$cur" "$full" >"$state"
else
  # Already at the fullscreen frame: nothing to remember
  rm -f "$state"
fi
