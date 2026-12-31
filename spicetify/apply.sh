#!/bin/bash
# Apply the current Spicetify theme to "Spotify TUI", a themed copy of Spotify.
# The normal /Applications/Spotify.app is only read, never changed.
#
#   apply.sh            apply theme changes
#   apply.sh --rebuild  start again from the current Spotify (after it updates)
#   apply.sh --no-open  apply, but leave Spotify closed
# The `theme` command runs this for you when the colors change.
#
# Theming changes files inside the app, so the copy has to be signed again
# afterwards or macOS calls it "damaged".
set -euo pipefail

SRC="/Applications/Spotify.app"
APP="$HOME/Applications/Spotify TUI.app"

if pgrep -x Spotify >/dev/null; then
  osascript -e 'tell application "Spotify" to quit' >/dev/null
  for _ in {1..50}; do pgrep -x Spotify >/dev/null || break; sleep 0.5; done
  if pgrep -x Spotify >/dev/null; then echo "Spotify is still open. Quit it and try again." >&2; exit 1; fi
fi

if [[ "${1:-}" == "--rebuild" || ! -d "$APP" ]]; then
  rm -rf "$APP"
  cp -cR "$SRC" "$APP"
  spicetify -n backup apply
else
  spicetify -n apply
fi

codesign --force --deep --sign - "$APP"
# macOS ties permissions (Apple Music, Downloads) to an app's signature, which is
# new after every apply, so it would ask again each time. This ties them to the
# app's ID instead. The normal Spotify has the same ID, so it also passes.
codesign --force --sign - -r='designated => identifier "com.spotify.client"' "$APP"
codesign --verify --deep --strict "$APP"
# macOS uses Cmd+Option+H for "Hide Others", which would beat the pane key in
# Extensions/panes.js. Move it to Ctrl+Option+Shift+Cmd+H, in Spotify only.
defaults write com.spotify.client NSUserKeyEquivalents -dict-add "Hide Others" '@~^$h'
[[ "${1:-}" == "--no-open" ]] || open "$APP"
