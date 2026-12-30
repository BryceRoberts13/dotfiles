#!/bin/sh
# When Alacritty is focused, show its front window title (tmux/shell often put context there).
APP=""
if [ "$SENDER" = "front_app_switched" ] && [ -n "$INFO" ]; then
  APP="$INFO"
else
  APP="$(osascript -e 'tell application "System Events" to get name of first application process whose frontmost is true' 2>/dev/null)"
fi
case "$(printf '%s' "$APP" | tr '[:upper:]' '[:lower:]')" in
  *alacritty*)
    TITLE="$(osascript -e 'tell application "System Events" to tell (first process whose frontmost is true) to if (count of windows) > 0 then return name of window 1 else return ""' 2>/dev/null)"
    TITLE="${TITLE:-}"
    SHORT="$(printf '%s' "$TITLE" | cut -c1-80)"
    sketchybar --set "$NAME" drawing=on label="⎸ ${SHORT}"
    ;;
  *)
    sketchybar --set "$NAME" drawing=off
    ;;
esac
