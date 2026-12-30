#!/bin/sh
[ "${BUTTON:-left}" != "left" ] && exit 0
IFACE="$(networksetup -listallhardwareports 2>/dev/null | awk '/Wi-Fi|AirPort/{getline; print $2; exit}')"
L0="Interface: ${IFACE:-unknown}"
L1=""
L2=""
L3=""
if [ -n "$IFACE" ]; then
  L1="$(networksetup -getairportnetwork "$IFACE" 2>&1 | tr -s ' ')"
  IP="$(ipconfig getifaddr "$IFACE" 2>/dev/null)"
  L2="IPv4: ${IP:-none}"
  L3="$(networksetup -getinfo "$IFACE" 2>/dev/null | head -n 6 | tr '\n' ' ' | tr -s ' ')"
else
  L1="Could not detect Wi‑Fi port (networksetup)."
fi
sketchybar --set wifi.0 label="$L0"
sketchybar --set wifi.1 label="$L1"
sketchybar --set wifi.2 label="$L2"
sketchybar --set wifi.3 label="$L3"
sketchybar --set wifi popup.drawing=toggle
