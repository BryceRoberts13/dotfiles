# Yazi + Alacritty + tmux (macOS, Chafa-only) — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Yazi image previews on **Alacritty + tmux** (macOS) using **Chafa** only. Repo has `yazi/yazi.toml`, tmux passthrough per [Yazi docs](https://yazi-rs.github.io/docs/image-preview#tmux). **Überzug++ is not part of this stack.** To remove it: `brew uninstall ueberzugpp` (no flags). If Brew refuses because something depends on it, keep it or resolve dependents first—**avoid** `--ignore-dependencies`, which can trigger **autoremove** of a large dependency tree.

**Architecture:** Design: `docs/superpowers/specs/2026-04-11-yazi-alacritty-chafa-design.md`. Repo root = `~/.config` (`bootstrap.sh`).

**Tech Stack:** Homebrew `yazi`, `chafa`; tmux ≥ 3.3; Alacritty.

**Supersedes for execution:** `docs/superpowers/plans/2026-04-06-yazi-alacritty-tmux.md` — same outcomes; this file is the **2026-04-11** Chafa-only checklist.

---

### File map

| Path                       | Action |
| -------------------------- | ------ |
| `yazi/yazi.toml`           | `[preview]` — limits + Chafa tuning. |
| `alacritty/alacritty.toml` | Optional `[env]` (e.g. `TERM_PROGRAM`). |
| `tmux/tmux.conf`           | Passthrough block present (verify Task 2). |

---

### Task 1: Verify Homebrew binaries

**Files:** none.

- [x] **Step 1:** `command -v yazi chafa` — each prints a path (Homebrew prefix OK). **Do not require `ueberzugpp`.**
- [x] **Step 2:** `yazi --version` and `tmux -V` (tmux 3.3+).
- [x] **Step 3:** No git commit.

---

### Task 2: Verify tmux passthrough

**Files:** `tmux/tmux.conf` (read-only unless missing).

- [x] **Step 1:** `allow-passthrough on`, `update-environment TERM`, `update-environment TERM_PROGRAM` present.
- [x] **Step 2:** No commit if already present.

---

### Task 3: `yazi/yazi.toml`

**Files:** `yazi/yazi.toml`

- [x] **Step 1:** `[preview]` with limits + optional Chafa tuning (`image_filter`, `image_quality`).
- [x] **Step 2:** Committed when added.

---

### Task 4: Diagnostics

**Files:** none.

- [x] **Step 1 (outside tmux):** `yazi --debug 2>&1 | rg -i 'Adapter|TERM|PROGRAM'` — expect **`Adapter.matches: Chafa`** on macOS+Alacritty.
- [ ] **Step 2 (inside tmux, manual):** In real Alacritty → tmux:

```bash
yazi --debug 2>&1 | rg -i 'Adapter|TERM_PROGRAM|Chafa'
```

Detached tmux can hit Yazi [TRT](https://yazi-rs.github.io/docs/faq#trt); use an interactive pane.

- [x] **Step 3:** SSH optional / manual.

---

### Task 5: Alacritty `[env]` (optional)

**Files:** `alacritty/alacritty.toml`

- [x] **Step 1–2:** `TERM_PROGRAM = "Alacritty"` if desired; commit if changed.

---

### Task 6: Manual acceptance

**Files:** none.

- [ ] Restart Alacritty if `alacritty.toml` changed.
- [ ] `tmux kill-server` once if passthrough was new; new session.
- [ ] Yazi on a `.png` → **Chafa** preview visible (not blank).
- [ ] Optional SSH — UI not garbled.

---

## Plan self-review

| Design item        | Task(s) |
| ------------------ | ------- |
| Chafa-only, no Überzug | 1, 4 |
| tmux passthrough   | 2       |
| `yazi/yazi.toml`   | 3       |

**Placeholder scan:** none.

---

## Execution handoff

Subagent-driven-development: Tasks **1 → 6** sequential; no parallel implementers.
