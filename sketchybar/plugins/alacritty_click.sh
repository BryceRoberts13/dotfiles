#!/bin/sh
[ "${BUTTON:-left}" != "left" ] && exit 0
APP="$(osascript -e 'tell application "System Events" to get name of first application process whose frontmost is true' 2>/dev/null)"
case "$(printf '%s' "$APP" | tr '[:upper:]' '[:lower:]')" in
  *alacritty*) ;;
  *)
    sketchybar --set alacritty_ctx popup.drawing=off
    exit 0
    ;;
esac
FULL="$(osascript -e 'tell application "System Events" to tell (first process whose frontmost is true) to if (count of windows) > 0 then return name of window 1 else return ""' 2>/dev/null)"
GEO="$(osascript <<'OSA'
tell application "System Events"
  tell (first process whose frontmost is true)
    if (count of windows) > 0 then
      set p to position of window 1
      set s to size of window 1
      return (item 1 of p as text) & "," & (item 2 of p as text) & "  " & (item 1 of s as text) & "x" & (item 2 of s as text)
    end if
  end tell
end tell
return ""
OSA
)"
sketchybar --set alacritty_ctx.0 label="Window title"
sketchybar --set alacritty_ctx.1 label="${FULL:-—}"
sketchybar --set alacritty_ctx.2 label="Position & size: ${GEO:-—}"
TMUX_LINE=""
if command -v tmux >/dev/null 2>&1; then
  TMUX_LINE="$(tmux list-sessions -F '#{session_name}: #{session_windows} windows' 2>/dev/null | head -n 3 | tr '\n' ' ')"
fi
sketchybar --set alacritty_ctx.3 label="${TMUX_LINE:-tmux not running or not in PATH}"
sketchybar --set alacritty_ctx popup.drawing=toggle
