#!/bin/sh
cli="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
if [ "$("$cli" --show-current-profile-name)" = "Off" ]; then
  exec "$cli" --select-profile "Shift Leader"
fi
exec "$cli" --select-profile "Off"
