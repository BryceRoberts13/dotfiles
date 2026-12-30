#!/bin/sh
[ "${BUTTON:-left}" != "left" ] && exit 0
BATT="$(pmset -g batt 2>/dev/null | tr '\n' ' ' | tr -s ' ')"
SYS="$(pmset -g therm 2>/dev/null | head -n 3 | tr '\n' ' ' | tr -s ' ')"
CYC="$(system_profiler SPPowerDataType 2>/dev/null | grep -i 'cycle count' | head -1 | sed 's/^ *//')"
sketchybar --set battery.0 label="${BATT:-No battery data}"
sketchybar --set battery.1 label="${SYS:-}"
sketchybar --set battery.2 label="${CYC:-}"
sketchybar --set battery popup.drawing=toggle
