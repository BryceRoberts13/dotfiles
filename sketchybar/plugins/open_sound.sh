#!/bin/sh
open /System/Library/PreferencePanes/Sound.prefpane 2>/dev/null || \
  open "x-apple.systempreferences:com.apple.Sound-Settings.extension" 2>/dev/null || true
