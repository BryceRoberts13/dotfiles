# JankyBorders setup (macOS)

## Goal

Run [JankyBorders](https://github.com/FelixKratz/JankyBorders) on this machine with configuration in the dotfiles repo, independent of AeroSpace or any specific tiling window manager.

## Constraints

- **WM-agnostic:** Do not start `borders` from AeroSpace `after-startup-command` so tiling manager experiments do not require border startup changes.
- **macOS only:** JankyBorders targets macOS 14+; future Linux/niri setups use different tooling.

## Approach

1. Install the `borders` binary via Homebrew: `FelixKratz/formulae` tap, package `borders`.
2. Store options in `~/.config/borders/bordersrc` (tracked in this repo as `borders/bordersrc`). The primary `borders` process reads this file when started with no CLI arguments (as the Homebrew service does).
3. Enable persistence with Homebrew services so borders runs at login without coupling to AeroSpace. On this machine the formula is started as `brew services start felixkratz/formulae/borders` (see `brew info borders` caveats if the name differs).

## Configuration

- Default appearance follows upstream README examples: `style=round`, sensible width, active/inactive colors (adjustable later).
- Runtime updates: invoking `borders` with options updates a running instance (per upstream docs).

## Out of scope

- AeroSpace config changes.
- Niri or non-macOS border solutions.
