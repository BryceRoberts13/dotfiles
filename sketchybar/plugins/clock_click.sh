#!/bin/sh
# Toggle clock popup; refresh detail rows on each click (cheap).
[ "${BUTTON:-left}" != "left" ] && exit 0
sketchybar --set clock.0 label="$(date '+%A %e %B %Y %H:%M:%S %Z')"
sketchybar --set clock.1 label="$(uptime | sed 's/^ *//')"
sketchybar --set clock.2 label="$(sw_vers -productName) $(sw_vers -productVersion) (build $(sw_vers -buildVersion))"
sketchybar --set clock popup.drawing=toggle
