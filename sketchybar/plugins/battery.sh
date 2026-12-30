#!/bin/sh
PERCENTAGE="$(pmset -g batt 2>/dev/null | grep -Eo '[0-9]+%' | head -1 | tr -d '%')"
CHARGING="$(pmset -g batt 2>/dev/null | grep -i 'AC Power')"

if [ -z "$PERCENTAGE" ]; then
  sketchybar --set "$NAME" label="?"
  exit 0
fi

LABEL="${PERCENTAGE}%"
if [ -n "$CHARGING" ]; then
  LABEL="⚡${LABEL}"
fi
sketchybar --set "$NAME" label="$LABEL"
