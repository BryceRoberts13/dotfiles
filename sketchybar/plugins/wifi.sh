#!/bin/sh
# Compact Wi‑Fi / link label. Full detail in popup (wifi_click.sh).
IFACE="$(networksetup -listallhardwareports 2>/dev/null | awk '/Wi-Fi|AirPort/{getline; print $2; exit}')"
if [ -z "$IFACE" ]; then
  sketchybar --set "$NAME" label="Wi‑Fi ?"
  exit 0
fi
RAW="$(networksetup -getairportnetwork "$IFACE" 2>&1)"
case "$RAW" in
  *"not associated"*|*"Wi-Fi power is currently off"*|*"AirPort is disabled"*)
    sketchybar --set "$NAME" label="Wi‑Fi off"
    ;;
  *"Current Wi-Fi Network:"*)
    SSID="${RAW#*Current Wi-Fi Network: }"
    sketchybar --set "$NAME" label="Wi‑Fi ${SSID}"
    ;;
  *)
    sketchybar --set "$NAME" label="Wi‑Fi …"
    ;;
esac
