# Yazi — drag-and-drop bridges (macOS, Alacritty + tmux) — design

**Date:** 2026-04-12  
**Scope:** Workflows that **approximate** “drag in” and “drag out” for [Yazi](https://yazi-rs.github.io/) on the **existing stack** ([`2026-04-11-yazi-alacritty-chafa-design.md`](./2026-04-11-yazi-alacritty-chafa-design.md): Alacritty → tmux → Yazi, Chafa previews).

## Problem statement

User wants **both**:

1. Move files **from Yazi** into **GUI targets** (browser uploads, Mail, etc.).
2. Bring files **from the OS** **into** the directory Yazi is showing.

Yazi is a **TUI**. The terminal does **not** expose a standard “drop file on this client rect → Yazi event” API. **Inbound** cannot mean true Finder-style drop onto the file list without leaving the terminal stack.

## Constraints (non-negotiable)

| Constraint | Implication |
| ---------- | ----------- |
| Alacritty + tmux | No Yazi-native OS DnD surface inside the pane. |
| macOS | `dragon` / X11-style tools are **not** the default story; **`open -R`** is reliable. |
| `ripdrag` (optional) | May give **real** drag handles; **stability on macOS is mixed** — treat as opt-in. |

## Approach summary

**Recommended combo:** **macOS-native outbound** + **paste-path / helper inbound**. Optionally add **`ripdrag`** for users who accept extra GUI + risk.

## Outbound (Yazi → other apps)

### Primary: reveal in Finder

- **Behavior:** Selected or hovered paths are **revealed in Finder**; user drags from Finder to any app.
- **Mechanism:** `keymap.toml` → [`shell`](https://yazi-rs.github.io/docs/configuration/keymap#shell) → `open -R` with Yazi substitutions (`%h` hovered, `%s` all selected). See upstream [keymap — `shell`](https://yazi-rs.github.io/docs/configuration/keymap#shell) for `%h`, `%s`, `%sN`.
- **Multi-selection:** `open -R` is defined per path; implementation may loop over `%s` paths in a small shell snippet (exact keymap left to implementation plan).

### Optional: `ripdrag` as drag source

- **Behavior:** Spawn a small window listing files as a **drag source** toward other apps without opening Finder first.
- **Trade-off:** Closer to “real” drag-out; **macOS reports crashes / odd behavior** — document as optional, not default dependency.

## Inbound (OS → current Yazi directory)

### Primary: path bridge (paste)

- **Behavior:** User gets a **filesystem path as text** (e.g. drag file onto terminal → many terminals paste path; or copy from Finder → `pbpaste` on macOS).
- **Mechanism (choose one in implementation):**
  - **Shell + interactive `shell`:** key opens Yazi `shell` with a command template; user pastes path(s); script **`mv` or `cp`** into current working directory (CWD), with quoting for spaces.
  - **Lua plugin:** use `ya.input` (or equivalent) to capture pasted path, then shell `mv`/`cp` to CWD — nicer UX, slightly more code.
- **Alacritty note:** File-drop → path paste behavior follows [Alacritty issues / platform behavior](https://github.com/alacritty/alacritty/issues/1301); not guaranteed identical to Apple Terminal. Spec only requires: **document** “drop or paste path, then confirm import.”

### Optional: `ripdrag` as drop target

- **Behavior:** User drops files onto **`ripdrag`** window; on completion, paths are piped or passed to a script that **imports into Yazi CWD** (user may need to run import while Yazi’s CWD matches desired folder, or script reads Yazi state — **implementation plan** picks simplest: import relative to **shell’s cwd** = Yazi’s cwd when `shell` runs from Yazi).

## Configuration artifacts (repo)

| Artifact | Role |
| -------- | ---- |
| `yazi/keymap.toml` (new) | Keybinds: reveal in Finder; optional import; optional `ripdrag` wrappers. |
| `yazi/yazi.toml` | Unchanged unless preview limits conflict (not expected). |
| Optional `yazi/plugins/...` | Only if Lua import UX is chosen over plain `shell`. |

## Verification

- **Outbound:** With file hovered or selected, keybind runs → **Finder** shows file(s); drag from Finder to another app succeeds.
- **Inbound:** With known path in clipboard (or pasted into prompt), import key → file appears under **current Yazi directory**; spaces / unicode paths handled (implementation must quote).
- **Optional `ripdrag`:** If installed, keybind starts tool; user completes one drag cycle without Yazi crash (manual smoke test only).

## Out of scope

- True OS **drop target** on the Yazi TUI grid (impossible without a different host / protocol).
- Replacing Alacritty with Kitty or iTerm2 for better DnD (could be a future note, not this task).
- Linux/Wayland-specific `dragon` setup (user stack here is macOS).

## Implementation handoff

**Implementation plan:** `docs/superpowers/plans/2026-04-12-yazi-drag-drop-implementation.md` — task checklists and verification steps live there; keybindings are in `yazi/keymap.toml`.

## Spec self-review

- No placeholders; scope is **bridges**, not native DnD.
- Consistent with existing Chafa / Alacritty / tmux Yazi specs.
- **Inbound** explicitly disambiguated: paste or helper window, not drop onto listing.
- **Multi-select + `open -R`**: called out for implementation loop — not left ambiguous as “single file only.”
