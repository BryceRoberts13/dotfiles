# Yazi on Alacritty + tmux (macOS) — design

**Date:** 2026-04-11  
**Scope:** **Alacritty → tmux → Yazi** on **macOS**, **Chafa-only** image previews (no **Überzug++** in this stack).

## Stack choice

- **Do not install or rely on Überzug++** here: on stock macOS + Alacritty, Yazi still uses **Chafa** ([`Adapter::matches`](https://github.com/sxyazi/yazi/blob/main/yazi-adapter/src/adapter.rs) only picks Überzug for **X11/Wayland** sessions). Überzug on `PATH` adds nothing for this setup.
- **Homebrew:** `yazi`, `chafa` only.

## How previews work

| Piece       | Role |
| ----------- | ---- |
| Alacritty | No built-in Kgp/Iip/Sixel for Yazi’s native image protocols. |
| tmux      | `allow-passthrough on` + `update-environment` — useful if you later use a **Sixel/Kitty-capable** outer terminal; harmless for Chafa-only. |
| Chafa     | In-terminal block/Unicode previews (what Yazi uses here). |
| Yazi      | Reads `~/.config/yazi/yazi.toml`; tune `[preview]` for quality vs CPU. |

## Configuration artifacts

1. **`tmux/tmux.conf`** — Yazi passthrough block (upstream [tmux section](https://yazi-rs.github.io/docs/image-preview#tmux)).
2. **`yazi/yazi.toml`** — `[preview]` limits + optional `image_filter` / `image_quality` for Chafa.
3. **`alacritty/alacritty.toml`** — Optional `TERM_PROGRAM` for terminal identification (other tools); not required for Chafa.

## Verification

- `yazi --debug` → **`Adapter.matches: Chafa`** on this stack is expected.
- Open a `.png` in Yazi → preview pane should show **Chafa** output, not blank.

## Out of scope

- Überzug++/XQuartz/X11 hacks on macOS.
- Remote SSH tuning beyond “no garbled UI.”

## Implementation handoff

Steps and checklists: `docs/superpowers/plans/2026-04-11-yazi-alacritty-implementation.md` (and historical `docs/superpowers/plans/2026-04-06-yazi-alacritty-tmux.md`).

## Spec self-review

- No placeholders.
- Matches Yazi upstream adapter behavior for macOS + Alacritty.
