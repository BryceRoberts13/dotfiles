# macOS Defaults Audit

Use this to compare your current macOS settings with `nix-darwin/macos-defaults.nix` and decide what to add.

## 1. Dump your current settings

```bash
cd ~/.config/nix-darwin
chmod +x scripts/dump-macos-defaults.sh
./scripts/dump-macos-defaults.sh
```

Save the output and compare with the sections below.

---

## 2. What's in macos-defaults.nix now

| Domain | Option | Value | What it does |
|--------|--------|-------|--------------|
| dock | autohide | true | Hide Dock when not in use |
| dock | show-recents | false | Don't show recent apps in Dock |
| dock | mru-spaces | false | Don't rearrange Spaces by recent use |
| NSGlobalDomain | AppleKeyboardUIMode | 3 | Tab to move focus between controls |
| NSGlobalDomain | InitialKeyRepeat | 15 | Key repeat delay (lower = faster start) |
| NSGlobalDomain | KeyRepeat | 2 | Key repeat speed (lower = faster) |
| finder | AppleShowAllFiles | true | Show hidden files |
| finder | _FXShowPosixPathInTitle | true | Show full path in Finder title bar |

---

## 3. Common options you might want to add

### Dock
| Option | Type | Example | Description |
|--------|------|---------|-------------|
| orientation | "bottom" \| "left" \| "right" | "left" | Dock position |
| tilesize | int | 48 | Icon size (default 64) |
| magnification | bool | true | Magnify icons on hover |
| largesize | 16–128 | 64 | Magnified size when hovering |
| launchanim | bool | false | Disable bounce animation |
| mineffect | "genie" \| "suck" \| "scale" | "scale" | Minimize animation |
| minimize-to-application | bool | true | Minimize into app icon |
| showhidden | bool | true | Dim hidden app icons |
| show-process-indicators | bool | true | Show dots under open apps |
| wvous-tl-corner | 1–14 | 4 | Hot corner: top-left (4=Desktop) |
| wvous-tr-corner | 1–14 | 2 | Hot corner: top-right (2=Mission Control) |
| wvous-bl-corner | 1–14 | 1 | Hot corner: bottom-left (1=Disabled) |
| wvous-br-corner | 1–14 | 1 | Hot corner: bottom-right |

### NSGlobalDomain (keyboard, display, trackpad)
| Option | Type | Example | Description |
|--------|------|---------|-------------|
| AppleInterfaceStyle | "Dark" | "Dark" | Dark mode |
| AppleShowAllExtensions | bool | true | Show file extensions |
| AppleShowScrollBars | "WhenScrolling" \| "Automatic" \| "Always" | "WhenScrolling" | Scrollbar visibility |
| NSAutomaticCapitalizationEnabled | bool | false | Disable auto-capitalization |
| NSAutomaticDashSubstitutionEnabled | bool | false | Disable smart dashes |
| NSAutomaticPeriodSubstitutionEnabled | bool | false | Disable smart periods |
| NSAutomaticQuoteSubstitutionEnabled | bool | false | Disable smart quotes |
| NSAutomaticSpellingCorrectionEnabled | bool | false | Disable auto-correct |
| com.apple.swipescrolldirection | bool | false | Natural scroll (false = traditional) |
| com.apple.keyboard.fnState | bool | true | F-keys as function keys (not media) |
| com.apple.mouse.tapBehavior | 1 | 1 | Tap to click |
| com.apple.trackpad.enableSecondaryClick | bool | true | Right-click |
| com.apple.trackpad.scaling | float | 1.5 | Trackpad speed (0–3) |

### Finder
| Option | Type | Example | Description |
|--------|------|---------|-------------|
| ShowStatusBar | bool | true | Status bar at bottom |
| ShowPathbar | bool | true | Path breadcrumbs |
| FXPreferredViewStyle | "icnv" \| "Nlsv" \| "clmv" \| "Flwv" | "clmv" | Default view (Column) |
| FXDefaultSearchScope | str | "SCcf" | Search current folder first |
| _FXSortFoldersFirst | bool | true | Folders first when sorting |
| CreateDesktop | bool | false | Hide desktop icons |
| NewWindowTarget | enum | "Home" | Default Finder window target |

### Trackpad (separate domain)
| Option | Type | Example | Description |
|--------|------|---------|-------------|
| TrackpadRightClick | 1 \| 2 | 1 | Two-finger or corner click |
| TrackpadThreeFingerTap | 0 \| 2 | 2 | Look up / middle click |
| TrackpadFourFingerHorizSwipe | 1–4 | 2 | Swipe between full-screen apps |
| TrackpadPinch | 1–4 | 4 | Pinch to zoom |
| TrackpadRotate | 1 \| 2 | 1 | Rotate gesture |
| TrackpadFourFingerVertSwipe | 1–4 | 2 | Mission Control / App Exposé |
| TrackpadThreeFingerVertSwipe | 1–4 | 2 | Mission Control / App Exposé |

---

## 4. Other nix-darwin domains

- **screensaver** — Screen saver, ask for password
- **loginwindow** — Login window options
- **SoftwareUpdate** — Auto check, auto download
- **ActivityMonitor** — Activity Monitor columns
- **CustomPreferences** — Arbitrary `defaults write` for domains nix-darwin doesn't cover

---

## 5. How to add options

Edit `nix-darwin/macos-defaults.nix` and add lines like:

```nix
system.defaults.dock.orientation = "left";
system.defaults.finder.ShowStatusBar = true;
system.defaults.NSGlobalDomain.AppleInterfaceStyle = "Dark";
```

Then run:

```bash
cd ~/.config/nix-darwin
darwin-rebuild switch --flake .
```

---

## 6. Values that need logout

- `AppleInterfaceStyle` (Dark mode)
- `AppleIconAppearanceTheme`

Log out and back in for these to take effect.
