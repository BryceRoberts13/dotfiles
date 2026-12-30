#!/bin/sh
[ "${BUTTON:-left}" != "left" ] && exit 0
IV="$(osascript -e 'input volume of (get volume settings)' 2>/dev/null)"
OV="$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)"
MUTED="$(osascript -e 'output muted of (get volume settings)' 2>/dev/null)"
sketchybar --set volume.0 label="Output volume: ${OV:-?}%  (muted: ${MUTED:-?})"
sketchybar --set volume.1 label="Input volume: ${IV:-?}%"
sketchybar --set volume.2 label="Use 'Open Sound settings…' below for the full routing UI."
sketchybar --set volume popup.drawing=toggle
