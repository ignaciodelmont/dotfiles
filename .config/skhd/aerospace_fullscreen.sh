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

# The focused window of the frontmost app, via Accessibility
win='tell application "System Events" to tell (first application process whose frontmost is true) to tell (first window whose value of attribute "AXMain" is true)'
frame() { osascript -e "$win to return (position as list) & (size as list)" 2>/dev/null; }

state="$state_dir/$wid"
cur=$(frame) || cur=""
[ -z "$cur" ] && exec aerospace fullscreen on

if [ -r "$state" ]; then
  { read -r saved; read -r full; } <"$state"
  if [ "$cur" = "$full" ] && [ -n "$saved" ]; then
    rm -f "$state"
    IFS=', ' read -r x y w h <<<"$saved"
    # Size, position, then size again: macOS clamps a size that doesn't fit at
    # the window's current position
    osascript -e "$win
      set size to {$w, $h}
      set position to {$x, $y}
      set size to {$w, $h}
    end tell" >/dev/null 2>&1
    exit 0
  fi
fi

aerospace fullscreen on

# Wait for the resize to land, then record the fullscreen frame
full=$cur
for _ in 1 2 3 4 5 6 7 8 9 10; do
  full=$(frame) || full=$cur
  [ "$full" != "$cur" ] && break
  /bin/sleep 0.1
done

mkdir -p "$state_dir"
if [ "$full" != "$cur" ]; then
  printf '%s\n%s\n' "$cur" "$full" >"$state"
else
  # Already at the fullscreen frame: nothing to remember
  rm -f "$state"
fi
