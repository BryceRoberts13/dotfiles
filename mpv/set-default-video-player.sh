#!/bin/sh
# Register Mpv.app and make it the default opener for movie files.
set -eu

APP="${1:-$HOME/.config/mpv/Mpv.app}"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

if [ ! -d "$APP" ]; then
  echo "missing app bundle: $APP" >&2
  exit 1
fi

chmod +x "$APP/Contents/MacOS/droplet"
"$LSREGISTER" -f "$APP"

mkdir -p "$HOME/Applications"
ln -sfn "$APP" "$HOME/Applications/Mpv.app"
"$LSREGISTER" -f "$HOME/Applications/Mpv.app"

swift - "$HOME/Applications/Mpv.app" <<'SWIFT'
import AppKit
import UniformTypeIdentifiers

let appURL = URL(fileURLWithPath: CommandLine.arguments[1])
let typeIDs = [
  "public.movie",
  "public.mpeg-4",
  "com.apple.quicktime-movie",
  "public.avi",
  "public.mpeg",
]

let group = DispatchGroup()
var failed = false

for typeID in typeIDs {
  guard let type = UTType(typeID) else {
    fputs("unknown type \(typeID)\n", stderr)
    failed = true
    continue
  }
  group.enter()
  NSWorkspace.shared.setDefaultApplication(at: appURL, toOpen: type) { error in
    if let error {
      fputs("failed \(typeID): \(error.localizedDescription)\n", stderr)
      failed = true
    } else {
      print("default for \(typeID): \(appURL.path)")
    }
    group.leave()
  }
}

group.wait()
exit(failed ? 1 : 0)
SWIFT
