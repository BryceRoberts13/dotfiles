#!/bin/sh
# AeroSpace-only. Swap tiling WM → replace this file + sketchybar item script path.
if ! command -v aerospace >/dev/null 2>&1; then
  sketchybar --set "$NAME" label="—"
  exit 0
fi

WS="$(aerospace list-workspaces --focused 2>/dev/null | head -1 | tr -d '\r')"
if [ -z "$WS" ]; then
  sketchybar --set "$NAME" label="—"
else
  sketchybar --set "$NAME" label="$WS"
fi
exit 0
