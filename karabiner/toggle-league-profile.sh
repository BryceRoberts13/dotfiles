#!/bin/sh
# ⌘⌥⌃C: enter League, or return to Shift Leader if League is already active.
cli="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
if [ "$("$cli" --show-current-profile-name)" = "League" ]; then
  exec "$cli" --select-profile "Shift Leader"
fi
exec "$cli" --select-profile "League"
