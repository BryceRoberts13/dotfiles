# Yazi drag-and-drop bridges — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add macOS-only Yazi keybindings that **reveal files in Finder** (drag-out bridge) and **import a path from the clipboard** into the current directory (drag-in bridge), matching `docs/superpowers/specs/2026-04-12-yazi-drag-drop-design.md`.

**Architecture:** New `yazi/keymap.toml` uses `[mgr.prepend_keymap]` entries with `for = "macos"`. Outbound uses `bash` + `open -R` with `%s` / `%h` fallback via a bash array. Inbound uses `pbpaste`, `head -n1`, and `ditto` (handles files and directories on macOS). Optional `ripdrag` stays commented in-file per spec (opt-in, flaky).

**Tech Stack:** Yazi ≥ preset `keymap-default.toml` layout, `/bin/bash`, `/usr/bin/pbpaste`, `/usr/bin/head`, `ditto`, Finder `open -R`.

---

## File map

| File | Action |
| ---- | ------ |
| `yazi/keymap.toml` | **Create** — schema line + two `[[mgr.prepend_keymap]]` blocks + optional commented `ripdrag` |
| `todos.md` | **Modify** — mark `yazi drag and drop?` done (`[x]`) |
| `docs/superpowers/specs/2026-04-12-yazi-drag-drop-design.md` | **Modify** — replace Implementation handoff placeholder with link to this plan |

---

### Task 1: Create `yazi/keymap.toml`

**Files:**

- Create: `yazi/keymap.toml`

- [x] **Step 1: Create the file with exact contents**

Create `yazi/keymap.toml` with the following body (copy verbatim; includes `$schema` for taplo / editor validation):

```toml
"$schema" = "https://yazi-rs.github.io/schemas/keymap.json"

# Drag / drop *bridges* (spec: docs/superpowers/specs/2026-04-12-yazi-drag-drop-design.md)
# ,O = reveal in Finder (selected → multi open -R; else hovered %h)
# ,I = import path from clipboard into CWD (ditto)

[[mgr.prepend_keymap]]
on = [ ",", "O" ]
for = "macos"
run = """shell -- bash -c 'files=(%s); if (( ${#files[@]} > 0 )); then for p in "${files[@]}"; do open -R "$p"; done; else open -R %h; fi'"""
desc = "Reveal in Finder (drag out via Finder)"

[[mgr.prepend_keymap]]
on = [ ",", "I" ]
for = "macos"
run = """shell -- bash -c 'src=$(/usr/bin/pbpaste | /usr/bin/head -n1); [ -n "$src" ] && [ -e "$src" ] && ditto "$src" .'"""
desc = "Import clipboard path into CWD (ditto)"

# Optional: install with `brew install ripdrag` — macOS stability mixed; uncomment if you want it.
# [[mgr.prepend_keymap]]
# on = [ ",", "D" ]
# for = "macos"
# run = "shell -- ripdrag %s"
# desc = "Ripdrag drag-out (optional)"
```

- [x] **Step 2: Validate TOML parses**

Run:

```bash
cd /Users/bryceroberts/.config && python3 -c "import tomllib; tomllib.load(open('yazi/keymap.toml','rb')); print('TOML OK')"
```

Expected: `TOML OK` (no exception).

---

### Task 2: Update spec handoff + todos, then commit

**Files:**

- Modify: `docs/superpowers/specs/2026-04-12-yazi-drag-drop-design.md` — in **Implementation handoff**, replace the sentence that says to create the plan with:  
  `Implementation plan: docs/superpowers/plans/2026-04-12-yazi-drag-drop-implementation.md`
- Modify: `todos.md` — change `- [ ] yazi drag and drop?` to `- [x] yazi drag and drop?`

- [x] **Step 1: Edit spec and todos as above**

- [x] **Step 2: Commit**

```bash
cd /Users/bryceroberts/.config && git add yazi/keymap.toml docs/superpowers/specs/2026-04-12-yazi-drag-drop-design.md todos.md docs/superpowers/plans/2026-04-12-yazi-drag-drop-implementation.md && git status && git commit -m "yazi: add macOS Finder + clipboard import keymaps

Add ,O (reveal in Finder with %s/%h fallback) and ,I (ditto from
pbpaste path). Spec handoff and todos updated; plan documents steps."
```

Expected: `git status` clean after commit; commit includes all four paths.

---

### Task 3: Manual verification (human or agent with GUI)

**Files:** none

- [ ] **Step 1: Outbound smoke**

In Alacritty + tmux, run `yazi` in any directory with at least one file. Hover a file, press `,O` (comma then capital O). Expected: Finder activates with file revealed. Multi-file: enter visual mode (`v`), select two files, `,O` — both revealed (multiple Finder operations).

- [ ] **Step 2: Inbound smoke**

Copy a file path to clipboard (from Finder: right-click file, copy as path if available, or `pwd` of a test file in another terminal). In Yazi, `cd` to an empty or safe test folder. Press `,I`. Expected: file or directory appears in CWD.

---

## Plan self-review (spec coverage)

| Spec section | Task |
| ------------ | ---- |
| Outbound `open -R` + multi | Task 1 bash array over `%s`, else `%h` |
| Inbound paste / clipboard bridge | Task 1 `pbpaste` + `ditto` |
| Optional `ripdrag` | Task 1 commented block |
| macOS focus | Task 1 `for = "macos"` |
| Artifacts table (`keymap.toml`) | Task 1 |
| Verification section | Task 3 |

No TBD/TODO lines in plan body.
