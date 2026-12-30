#!/usr/bin/env bash
# Unloads com.bryceroberts.aerospace-profile LaunchAgent if plist exists. Safe to run repeatedly.
set -euo pipefail
PLIST_NAME="com.bryceroberts.aerospace-profile.plist"
PLIST_PATH="${HOME}/Library/LaunchAgents/${PLIST_NAME}"

if [[ ! -f "$PLIST_PATH" ]]; then
  echo "No plist at $PLIST_PATH — nothing to unload."
  exit 0
fi

launchctl unload "$PLIST_PATH" 2>/dev/null || true
echo "Unload issued for $PLIST_PATH (harmless if not loaded)."
echo "To stop future loads: remove plist from LaunchAgents if you no longer want display-driven aerospace profile switching."
