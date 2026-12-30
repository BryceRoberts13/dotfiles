# Yazi + Alacritty + tmux Implementation Plan

> **Execution status (2026-04-11):** Tracking moved to `docs/superpowers/plans/2026-04-11-yazi-alacritty-implementation.md` and `docs/superpowers/specs/2026-04-11-yazi-alacritty-chafa-design.md` (Chafa-only; **no Überzug++** on this macOS stack). This file stays as the original checklist / reference.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Install Yazi with Homebrew **`yazi`** and **`chafa`** (Chafa previews on macOS+Alacritty; **omit Überzug++** unless you are on X11/Wayland elsewhere), add upstream tmux image-passthrough settings, add minimal `yazi/yazi.toml`, verify `yazi --debug` shows a sane `Adapter` inside Alacritty and inside `tmux`, and confirm SSH sessions still run Yazi without garbled output.

**Architecture:** Dotfiles repo root is `~/.config` (see `bootstrap.sh`). New config lives at `yazi/yazi.toml`. `tmux/tmux.conf` gains a single commented block (three `set` lines) from [Yazi image preview — tmux](https://yazi-rs.github.io/docs/image-preview#tmux). Alacritty stays default unless debug shows wrong detection—do not overwrite `TERM` without cause. **Reality check:** Stock macOS + Alacritty → Yazi uses **Chafa** ([adapter selection](https://github.com/sxyazi/yazi/blob/main/yazi-adapter/src/adapter.rs)). Überzug++ is only for **X11/Wayland** sessions, not typical macOS Quartz. Passthrough block remains correct for Sixel/Kitty-class terminals later.

**Tech Stack:** Homebrew (`yazi`, `chafa`), tmux ≥ 3.3 (for `allow-passthrough`), Alacritty, fish (optional convenience only).

---

### File map


| Path                       | Action                                                                               |
| -------------------------- | ------------------------------------------------------------------------------------ |
| `tmux/tmux.conf`           | Append tmux image block (after `set -s escape-time 50`, before TPM block).           |
| `alacritty/alacritty.toml` | Modify only if Task 5 diagnostic requires an explicit `[env]` key (document change). |
| `yazi/yazi.toml`           | Create: `[preview]` limits.                                                          |


---

### Task 1: Install binaries

**Files:** none in repo yet.

- **Step 1: Install Yazi and preview helpers**

```bash
brew install yazi chafa
```

Expected: `command -v yazi chafa` each print a path under `/opt/homebrew/bin` or `/usr/local/bin`. **Skip** `ueberzugpp` for this macOS+Alacritty stack unless you know you need X11/Wayland previews.

- **Step 2: Optional version note (manual)**

```bash
tmux -V
yazi --version
```

Expected: tmux 3.3+ (Homebrew current). If `tmux -V` is older, `brew upgrade tmux` then re-test.

- **Step 3: Commit**

No repo file changes in Task 1 unless you document versions in plan checkboxes only. Skip commit or commit a no-op is unnecessary—**omit commit** for Task 1.

---

### Task 2: tmux passthrough (Yazi upstream)

**Files:**

- Modify: `tmux/tmux.conf`
- **Step 1: Insert block** immediately after line 7 (`set -s escape-time 50`) and before line 9 (`unbind C-b`). Use this exact text:

```tmux
# Yazi image preview (https://yazi-rs.github.io/docs/image-preview#tmux)
set -g allow-passthrough on
set -ga update-environment TERM
set -ga update-environment TERM_PROGRAM
```

- **Step 2: Reload instruction**

User must restart tmux server once for passthrough:

```bash
tmux kill-server
```

Then start a new session. Expected: existing keybindings/plugins unchanged.

- **Step 3: Commit**

```bash
git add tmux/tmux.conf
git commit -m "tmux: allow passthrough for Yazi image previews"
```

---

### Task 3: Minimal Yazi config

**Files:**

- Create: `yazi/yazi.toml`
- **Step 1: Create file** with:

```toml
# https://yazi-rs.github.io/docs/configuration/yazi
[preview]
max_width = 2048
max_height = 2048
wrap = "no"
tab_size = 4
```

Adjust numbers later if CPU/cache too high; these match common defaults in docs.

- **Step 2: Commit**

```bash
git add yazi/yazi.toml
git commit -m "yazi: add preview limits in yazi.toml"
```

---

### Task 4: Diagnostics (local + tmux + SSH mindset)

**Files:** none.

- **Step 1: Outside tmux** (Alacritty):

```bash
yazi --debug 2>&1 | rg -i "Adapter|TERM|SSH"
```

Expected: On macOS+Alacritty, **`Adapter.matches: Chafa`** is normal. `X11`/`Wayland` only on Linux-style sessions with Überzug++ installed—not an error.

- **Step 2: Inside tmux** (same machine): start interactive tmux, run `yazi --debug`, read `Adapter.matches` per [protocol table](https://yazi-rs.github.io/docs/image-preview#protocol). Optional capture: `yazi --debug 2>&1 | tee /tmp/yazi-debug-tmux.txt` then `rg -i Adapter /tmp/yazi-debug-tmux.txt`.
- **Step 3: SSH check (optional if remote available)**

On SSH session without graphical forwarding, run `yazi --debug` and confirm adapter is not assuming Sixel on server; open Yazi briefly—no control-character garbage. If garbage appears, capture `TERM` on remote and report; do not change server config in this task.

---

### Task 5: Alacritty only if needed

**Files:**

- Modify: `alacritty/alacritty.toml` (conditional)
- **Step 1:** If Task 4 shows wrong terminal detection (e.g. empty `TERM_PROGRAM`), add under existing `[env]`:

```toml
TERM_PROGRAM = "Alacritty"
```

(Only if debug proves need; many Alacritty builds already set this.)

- **Step 2: Commit** (if file changed)

```bash
git add alacritty/alacritty.toml
git commit -m "alacritty: set TERM_PROGRAM for Yazi adapter detection"
```

---

### Task 6: Manual acceptance (spec checklist)

- tmux: splits, prefix `C-Space`, mouse, plugins load (TPM).
- nvim/quick sanity in tmux: colors normal.
- Yazi: open folder with `.png`, preview pane shows content (bitmap overlay or Chafa blocks—not blank).
- SSH: Yazi starts; preview degrades without breaking UI.

---

## Plan self-review


| Spec requirement            | Task                                      |
| --------------------------- | ----------------------------------------- |
| Yazi in Alacritty + tmux    | Tasks 1–3, 4                              |
| Image preview when possible | Tasks 1 (`yazi`/`chafa`), 2 passthrough |
| SSH / no garble             | Task 4 step 3, Task 6                     |
| Additive / rollback         | Task 2 small block; Task 3 new dir        |
| Upgrades OK                 | Task 1 optional tmux upgrade              |


**Placeholder scan:** none.

**Type/consistency:** tmux directives match Yazi docs wording.

---

## Execution handoff

After this file is committed, implement with **subagent-driven-development**: one subagent per Task (1→6), sequential only, no parallel implementers. After each task: spec compliance review, then code quality review, per skill.