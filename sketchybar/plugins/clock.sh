#!/bin/sh
# Bar: weekday, day-of-month, month, time with seconds (1 Hz in sketchybarrc).
sketchybar --set "$NAME" label="$(date '+%a %e %b %H:%M:%S')"
