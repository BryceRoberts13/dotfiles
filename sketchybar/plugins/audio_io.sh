#!/bin/sh
# Default input/output device names. Prefer Homebrew switchaudio-osx if installed.
OUT=""
IN=""
if command -v SwitchAudioSource >/dev/null 2>&1; then
  OUT="$(SwitchAudioSource -c output -t output 2>/dev/null)"
  IN="$(SwitchAudioSource -c input -t input 2>/dev/null)"
elif [ -x /opt/homebrew/bin/SwitchAudioSource ]; then
  OUT="$(/opt/homebrew/bin/SwitchAudioSource -c output -t output 2>/dev/null)"
  IN="$(/opt/homebrew/bin/SwitchAudioSource -c input -t input 2>/dev/null)"
fi
if [ -z "$OUT" ] && [ -z "$IN" ]; then
  SP="$(system_profiler SPAudioDataType 2>/dev/null)"
  OUT="$(printf '%s\n' "$SP" | awk -F': ' '/Default Output Device:/ {print $2; exit}')"
  IN="$(printf '%s\n' "$SP" | awk -F': ' '/Default Input Device:/ {print $2; exit}')"
fi
OUT="${OUT:-?}"
IN="${IN:-?}"
O_SHORT="$(printf '%s' "$OUT" | cut -c1-18)"
I_SHORT="$(printf '%s' "$IN" | cut -c1-18)"
sketchybar --set "$NAME" label="in ${I_SHORT} · out ${O_SHORT}"
