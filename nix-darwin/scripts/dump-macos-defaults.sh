#!/usr/bin/env bash
# Dump current macOS defaults that map to nix-darwin system.defaults.
# Run this to compare your current setup with macos-defaults.nix.
# Usage: ./dump-macos-defaults.sh

set -e

# Keys that map to nix-darwin options (grep for these in the output)
RELEVANT_KEYS="autohide|show-recents|mru-spaces|orientation|tilesize|magnification|largesize|launchanim|mineffect|minimize-to-application|showhidden|show-process-indicators|wvous-"

echo "=== Dock (com.apple.dock) ==="
echo "# Relevant keys: autohide, show-recents, mru-spaces, orientation, tilesize, magnification, launchanim, mineffect, wvous-*"
defaults read com.apple.dock 2>/dev/null | grep -E "($RELEVANT_KEYS)" || true

echo ""
echo "=== NSGlobalDomain (keyboard, trackpad, scroll) ==="
echo "# Relevant: InitialKeyRepeat, KeyRepeat, AppleKeyboardUIMode, AppleShowAllFiles, AppleInterfaceStyle, swipescrolldirection, trackpad.*, keyboard.fnState"
defaults read -g 2>/dev/null | grep -E "(InitialKeyRepeat|KeyRepeat|AppleKeyboardUIMode|AppleShowAllFiles|AppleShowAllExtensions|AppleInterfaceStyle|ApplePressAndHoldEnabled|AppleShowScrollBars|swipescrolldirection|trackpad\.|mouse\.tapBehavior|keyboard\.fnState)" || true

echo ""
echo "=== Finder (com.apple.finder) ==="
echo "# Relevant: AppleShowAllFiles, ShowStatusBar, ShowPathbar, FXPreferredViewStyle, _FXShowPosixPathInTitle, _FXSortFoldersFirst"
defaults read com.apple.finder 2>/dev/null | grep -E "(AppleShowAllFiles|ShowStatusBar|ShowPathbar|FXPreferredViewStyle|FXDefaultSearchScope|_FXShowPosixPathInTitle|_FXSortFoldersFirst|CreateDesktop|NewWindowTarget)" || true

echo ""
echo "=== Trackpad (com.apple.AppleMultitouchTrackpad) ==="
defaults read com.apple.AppleMultitouchTrackpad 2>/dev/null | grep -E "(Clicking|TrackpadRightClick|TrackpadThreeFingerTap|TrackpadFourFingerHorizSwipe|TrackpadPinch|TrackpadRotate|TrackpadFourFingerVertSwipe|TrackpadThreeFingerVertSwipe)" || true
