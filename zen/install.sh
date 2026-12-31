#!/bin/bash
# Turn the Zen theme on or off. Restart Zen afterwards.
#   install.sh            link the theme into Zen's current profile
#   install.sh --remove   take it out again
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)/chrome"
ZEN="$HOME/Library/Application Support/zen"
PREF='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'

# the profile this copy of Zen opens by default
rel="$(awk -F= '/^\[Install6ED35B3CA1B5D3AF\]/{f=1;next} /^\[/{f=0} f&&$1=="Default"{print $2;exit}' "$ZEN/profiles.ini")"
[[ -n "$rel" ]] || rel="$(awk -F= '/^\[Install/{f=1;next} /^\[/{f=0} f&&$1=="Default"{print $2;exit}' "$ZEN/profiles.ini")"
PROFILE="$ZEN/$rel"
[[ -n "$rel" && -d "$PROFILE" ]] || { echo "Couldn't find Zen's profile." >&2; exit 1; }

if [[ "${1:-}" == "--remove" ]]; then
  for f in "$SRC"/*; do
    link="$PROFILE/chrome/$(basename "$f")"
    if [[ -L "$link" ]]; then rm "$link"; fi
  done
  echo "Theme removed. Restart Zen."
  exit 0
fi

mkdir -p "$PROFILE/chrome"
for f in "$SRC"/*; do
  link="$PROFILE/chrome/$(basename "$f")"
  if [[ -e "$link" && ! -L "$link" ]]; then echo "Already exists, not touching: $link" >&2; exit 1; fi
  ln -sfn "$f" "$link"
done
grep -qsF "$PREF" "$PROFILE/user.js" || echo "$PREF" >> "$PROFILE/user.js"
echo "Theme linked into: $PROFILE"
echo "Restart Zen to see it."
