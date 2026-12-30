# Yazi + Alacritty + tmux (image previews, safe local + SSH)

## Goal

Run [Yazi](https://github.com/sxyazi/yazi) as primary TUI file manager inside **Alacritty** and **tmux**, with **bitmap image previews when stack supports** (Sixel passthrough), and **graceful fallback** when not (SSH, older terminals, missing features).

## Constraints

- **Local:** Real thumbnails preferred inside tmux when Alacritty + tmux versions allow Sixel passthrough.
- **Remote / SSH:** No assumption of Sixel; previews must degrade without garbled UI or hard dependency on server graphics.
- **Safety:** Additive config where possible; existing tmux workflow (prefix, splits, colors, TPM plugins) must keep working; document rollback (revert `tmux.conf`, `alacritty.toml`, `yazi/`).
- **Upgrades OK:** Homebrew updates for tmux and Alacritty acceptable if needed for passthrough; verify after upgrade.

## Approach

1. **Baseline:** Confirm Alacritty image/Sixel behavior **outside** tmux (optional one-off test), then enable tmux passthrough.
2. **tmux:** Add documented block: `allow-passthrough` and `terminal-features` (or equivalent for this tmux version) so client programs can emit Sixel sequences to outer terminal. Do not rip out existing `default-terminal` / true-color overrides without cause.
3. **Alacritty:** Minimal edits—only what docs require for Sixel on this platform; keep theme, font, `option_as_alt`, keyboard bindings unless conflict.
4. **Yazi:** New `~/.config/yazi` (repo path `yazi/`): install via Homebrew; configure preview backends with **ordered fallback**: try Sixel-capable path locally, then Chafa (or similar block preview) or static placeholder when `SSH_CONNECTION` set or capability missing.
5. **Verification checklist (before “done”):** tmux + nvim + shell colors/keys/mouse unchanged; Yazi in tmux shows bitmap on sample image; SSH session: Yazi usable, preview degrades cleanly.

## Out of scope

- Kitty graphics protocol (Alacritty not target).
- Dedicated second terminal for previews unless later unblock proves necessary.
- Nix Home Manager packaging.

## References (implementation phase)

- Yazi docs: preview plugins / image backend options for current release.
- tmux: `allow-passthrough`, `terminal-features` sixel notes for installed version.
- Alacritty changelog / docs: Sixel on macOS for installed version.
