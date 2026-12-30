#!/bin/sh
if [ "$SENDER" = "front_app_switched" ] && [ -n "$INFO" ]; then
  sketchybar --set "$NAME" label="$INFO"
  exit 0
fi
APP="$(osascript -e 'tell application "System Events" to get name of first application process whose frontmost is true' 2>/dev/null)"
sketchybar --set "$NAME" label="${APP:-…}"
