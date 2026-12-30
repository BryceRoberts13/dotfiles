# SketchyBar setup (design)

**Date:** 2026-04-06  
**Repo:** `~/.config` (this dotfiles repo; full tree symlinked to `~/.config` via `bootstrap.sh`).

## Goals

- Replace reliance on the stock macOS menu bar for status (SketchyBar as primary bar).
- Intentional default items: time, battery, volume, focused app; AeroSpace workspace on the left.
- AeroSpace integration lives in a **WM-specific seam** (`sketchybar/wm/`) so swapping tiling WMs later mostly replaces that layer.
- SketchyBar starts via **Homebrew service** (`brew services start sketchybar`), not coupled to AeroSpace lifecycle.

## Non-goals

- Nerd Font icon glyphs (avoid hard dependency on patched fonts); prefer Helvetica/SF Pro + labels where needed.
- Wi‑Fi / network widget in v1 (add later if desired).
- AeroSpace config callbacks for every workspace switch (use polling for workspace label instead; keeps `aerospace.toml` free of SketchyBar references).

## Layout (repo paths → runtime)

| Path | Role |
|------|------|
| `sketchybar/sketchybarrc` | Bar defaults, item declarations, `sketchybar --update`. |
| `sketchybar/plugins/` | Generic items: clock, battery, volume, front_app. |
| `sketchybar/wm/aerospace.sh` | Only AeroSpace: `aerospace list-workspaces --focused`; degrades if CLI or server unavailable. |

Runtime: `~/.config/sketchybar/` (same as repo subtree after bootstrap).

## Stock menu bar

- Document manual step: **System Settings → Control Center → Menu Bar** (or **Desktop & Dock → Menu Bar**) — enable auto-hide / “Automatically hide and show the menu bar” so SketchyBar can occupy the top edge without duplicate chrome. Exact UI strings vary by macOS version.
- Optional: mention `defaults` keys only if verified on target OS; prefer Settings to avoid wrong plist keys across versions.

## Error handling

- `wm/aerospace.sh` must `exit 0` always; on failure set label to `—` or `off` and never spam logs.

## Verification

- `brew install sketchybar` and `brew services start sketchybar` (or restart service after config change).
- `sketchybar --reload`; items visible; with AeroSpace stopped, workspace item shows fallback.

## Revision (2026-04-11)

- **Clock:** 1 Hz updates; `+%e` day-of-month; seconds; left-click popup (full date, uptime, macOS version/build).
- **Wi‑Fi:** SSID / off state on bar; click popup (interface, `networksetup` line, IPv4, adapter summary).
- **Battery:** click popup (`pmset -g batt`, therm summary, cycle count if available).
- **Audio:** bar shows truncated default input/output names (`SwitchAudioSource` if installed, else `system_profiler SPAudioDataType`); click popup lists devices / profiler excerpt. Optional: `brew install switchaudio-osx`.
- **Volume:** bar shows output %; click popup shows input/output volumes + muted; separate row runs `open_sound.sh` for Sound settings.
- **Alacritty:** when front app name matches `*alacritty*`, center item shows truncated **window 1** title; click popup (full title, position & size, first tmux sessions if `tmux` in PATH — not pane-accurate without shell `TMUX` env).
- **Popups:** parent `click_script` toggles `popup.drawing`; children live under `popup.<parent>` per [SketchyBar popups](https://felixkratz.github.io/SketchyBar/config/popups).

## References

- [SketchyBar](https://github.com/felixkratz/sketchybar)
- [SketchyBar config docs](https://felixkratz.github.io/SketchyBar/) (commands / events)
- [AeroSpace](https://github.com/nikitabobko/AeroSpace) (`aerospace` CLI)
