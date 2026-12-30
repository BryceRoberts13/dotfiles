#!/bin/sh
if [ "$SENDER" = "volume_change" ] && [ -n "$INFO" ]; then
  sketchybar --set "$NAME" label="${INFO}%"
  exit 0
fi
VOL="$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)"
if [ -z "$VOL" ]; then
  sketchybar --set "$NAME" label="—"
else
  sketchybar --set "$NAME" label="${VOL}%"
fi
