#!/bin/sh
# Shift Leader + G: focus Grok Build in the classic IDE, not the agent window.
#
# Raising an existing editor is a compiled helper, so it stays as fast as
# `open -a`. A new classic window is created only when none is open.

set -eu

PATH="/usr/bin:/bin:/usr/sbin:/sbin"
CURSOR="/Applications/Cursor.app/Contents/Resources/app/bin/cursor"
SRC="${HOME}/.config/karabiner/cursor-ide-window.swift"
BIN="${HOME}/.local/bin/cursor-ide-window"
STATE="${HOME}/.local/state/cursor-ide-window"
LOG="${HOME}/Library/Logs/open-cursor-ide.log"

mkdir -p "${HOME}/.local/bin" "${HOME}/.local/state" "${HOME}/Library/Logs"
exec 2>>"$LOG"
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >&2; }

if [ ! -x "$BIN" ] || [ "$SRC" -nt "$BIN" ]; then
  log "compiling cursor-ide-window"
  /usr/bin/swiftc -O -o "$BIN" "$SRC"
fi

remember() {
  printf '%s\n' "$1" >"$STATE"
  log "remembered IDE window $1"
}

saved=""
if [ -f "$STATE" ]; then
  saved=$(/bin/cat "$STATE")
  case "$saved" in
    ''|*[!0-9]*)
      saved=""
      ;;
  esac
fi

if focused=$("$BIN" focus "$saved"); then
  case "$focused" in
    ''|*[!0-9]*)
      log "helper returned no window"
      ;;
    *)
      if [ "$focused" != "$saved" ]; then
        remember "$focused"
      fi
      log "focused IDE window $focused"
      exit 0
      ;;
  esac
fi

if [ ! -x "$CURSOR" ]; then
  log "missing $CURSOR"
  exit 1
fi

before=$("$BIN" list 2>/dev/null || true)
log "opening classic IDE"
"$CURSOR" --classic --new-window

new_id=""
i=0
while [ "$i" -lt 16 ]; do
  after=$("$BIN" list 2>/dev/null || true)
  new_id=$(/usr/bin/python3 -c '
import sys
before, after = sys.argv[1], sys.argv[2]
seen = set()
for line in before.splitlines():
    wid = line.split("\t", 1)[0]
    if wid:
        seen.add(wid)
for line in after.splitlines():
    wid = line.split("\t", 1)[0]
    if wid and wid not in seen:
        print(wid)
        break
' "$before" "$after")
  if [ -n "$new_id" ]; then
    break
  fi
  i=$((i + 1))
  /bin/sleep 0.2
done

if [ -z "$new_id" ]; then
  new_id=$("$BIN" focus 2>/dev/null || true)
fi

if [ -z "$new_id" ]; then
  log "classic window did not appear"
  exit 1
fi

remember "$new_id"
"$BIN" raise "$new_id" >/dev/null 2>&1 || true
log "opened classic window $new_id"
