#!/bin/sh
[ "${BUTTON:-left}" != "left" ] && exit 0
LIST=""
if command -v SwitchAudioSource >/dev/null 2>&1; then
  LIST="$(SwitchAudioSource -a -t output 2>/dev/null; echo "---"; SwitchAudioSource -a -t input 2>/dev/null)"
elif [ -x /opt/homebrew/bin/SwitchAudioSource ]; then
  LIST="$(/opt/homebrew/bin/SwitchAudioSource -a -t output 2>/dev/null; echo "---"; /opt/homebrew/bin/SwitchAudioSource -a -t input 2>/dev/null)"
fi
if [ -z "$LIST" ]; then
  LIST="$(system_profiler SPAudioDataType 2>/dev/null | head -n 80)"
fi
# Popup rows: split long blob into a few wide rows (no scroll in SketchyBar)
R0="$(printf '%s' "$LIST" | cut -c1-120)"
R1="$(printf '%s' "$LIST" | cut -c121-240)"
R2="$(printf '%s' "$LIST" | cut -c241-360)"
sketchybar --set audio_io.0 label="${R0:-—}"
sketchybar --set audio_io.1 label="${R1:-}"
sketchybar --set audio_io.2 label="${R2:-}"
sketchybar --set audio_io.3 label="Tip: brew install switchaudio-osx for fast device queries."
sketchybar --set audio_io popup.drawing=toggle
