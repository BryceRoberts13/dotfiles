#!/bin/sh
# Finder ⌘O: open folder selection in Cursor; videos play in mpv; other files via Launch Services.
# Do not synthesize ⌘O (that would re-enter this Karabiner map).
# Karabiner needs Automation permission for Finder (System Settings → Privacy & Security
# → Automation → karabiner_console_user_server → Finder), or osascript fails with -1743.

set -eu

PATH="/usr/bin:/bin:/usr/sbin:/sbin:${PATH:-}"

LOG="$HOME/Library/Logs/open-finder-selection-in-cursor.log"
exec 2>>"$LOG"
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >&2; }

# One AppleScript pass. First line is FOLDER, FILE, or EMPTY; remaining lines are paths.
# Avoid AppleScript possessives — bash 3.2 /bin/sh misparses apostrophes inside "$(...)".
if ! result="$(
  osascript <<'APPLESCRIPT'
tell application "Finder"
  set sel to selection
  if (count of sel) is 0 then
    return "EMPTY"
  end if

  set allFolders to true
  set out to ""
  repeat with anItem in sel
    set resolved to contents of anItem
    if class of resolved is alias file then
      try
        set resolved to original item of resolved
      end try
    end if
    if class of resolved is not folder then
      set allFolders to false
    end if
    set p to POSIX path of (resolved as alias)
    if out is "" then
      set out to p
    else
      set out to out & linefeed & p
    end if
  end repeat

  if allFolders then
    return "FOLDER" & linefeed & out
  end if
  return "FILE" & linefeed & out
end tell
APPLESCRIPT
)"; then
  log "osascript failed (Finder Automation permission?)"
  exit 1
fi

kind=$(printf '%s\n' "$result" | head -n 1)
paths=$(printf '%s\n' "$result" | tail -n +2)
log "kind=$kind"

[ "$kind" = "EMPTY" ] && exit 0
[ -n "$paths" ] || exit 0

set --
while IFS= read -r path || [ -n "$path" ]; do
  [ -n "$path" ] || continue
  set -- "$@" "$path"
done <<EOF
$paths
EOF

[ "$#" -gt 0 ] || exit 0

if [ "$kind" = "FOLDER" ]; then
  exec open -a /Applications/Cursor.app "$@"
fi

is_video() {
  [ -f "$1" ] || return 1
  mime=$(/usr/bin/file -b --mime-type "$1" 2>/dev/null || true)
  case "$mime" in
    video/*) return 0 ;;
  esac
  ext=$(printf '%s' "${1##*.}" | tr '[:upper:]' '[:lower:]')
  case "$ext" in
    mp4|m4v|mov|mkv|webm|avi|mpg|mpeg|wmv|flv|3gp|ts|m2ts|mts|ogv) return 0 ;;
  esac
  return 1
}

videos=""
others=""
video_count=0
other_count=0
for path in "$@"; do
  if is_video "$path"; then
    videos="${videos}${path}
"
    video_count=$((video_count + 1))
  else
    others="${others}${path}
"
    other_count=$((other_count + 1))
  fi
done

if [ "$video_count" -gt 0 ]; then
  mpv_bin="/opt/homebrew/bin/mpv"
  if [ ! -x "$mpv_bin" ]; then
    log "mpv missing; falling back to open for videos"
    # shellcheck disable=SC2086
    set --
    while IFS= read -r path || [ -n "$path" ]; do
      [ -n "$path" ] || continue
      set -- "$@" "$path"
    done <<EOF
$videos
EOF
    open "$@"
  else
    set --
    while IFS= read -r path || [ -n "$path" ]; do
      [ -n "$path" ] || continue
      set -- "$@" "$path"
    done <<EOF
$videos
EOF
    log "mpv $*"
    nohup "$mpv_bin" -- "$@" >/dev/null 2>&1 &
  fi
fi

if [ "$other_count" -gt 0 ]; then
  set --
  while IFS= read -r path || [ -n "$path" ]; do
    [ -n "$path" ] || continue
    set -- "$@" "$path"
  done <<EOF
$others
EOF
  exec open "$@"
fi

exit 0
