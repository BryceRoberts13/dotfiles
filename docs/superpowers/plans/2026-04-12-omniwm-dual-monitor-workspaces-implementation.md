# OmniWM dual-monitor workspaces — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Repo contains **operator checklist** and **Phase B IPC notes** so you can finish **Phase A** in OmniWM Settings (monitor pins + App Rules), run **plug/unplug acceptance tests**, and optionally wire **local-only** `omniwmctl` automation if App Rules leave stale windows after topology changes.

**Architecture:** Spec [`docs/superpowers/specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md`](../specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md). Phase A is **human-in-OmniWM-GUI** + export `settings.json`; repo gains **markdown runbooks** only (no SketchyBar). Phase B documents **`omniwmctl`** per [OmniWM IPC & CLI](https://github.com/BarutSRB/OmniWM/blob/main/docs/IPC-CLI.md) plus an optional **Hammerspoon** screen-watcher sketch (local, no network).

**Tech Stack:** OmniWM Settings GUI, `omniwmctl` (IPC on), bash, optional Hammerspoon Lua.

---

### File map

| Path | Responsibility |
|------|------------------|
| `docs/superpowers/plans/2026-04-12-omniwm-dual-monitor-workspaces-implementation.md` | This plan; update checkboxes when tasks complete. |
| `omniwm/HOTPLUG-CHECKLIST.md` | **Create:** ordered Phase A checklist + acceptance test table + export reminder. |
| `omniwm/PHASE-B-IPC.md` | **Create:** enable IPC, `omniwmctl query` / `rule apply` / `workspace focus-name` examples, debounce guidance, optional Hammerspoon watcher stub. |
| `omniwm/README.md` | **Modify:** link to the two new files under Dual-monitor section. |

---

### Task 1: Operator hotplug checklist

**Files:**
- Create: `omniwm/HOTPLUG-CHECKLIST.md`
- Modify: `omniwm/README.md` (add bullet links after Dual-monitor operator notes)

- [x] **Step 1:** Create `omniwm/HOTPLUG-CHECKLIST.md` with the following structure (fill prose verbatim below).

```markdown
# OmniWM hotplug checklist (built-in + one external)

Spec: [Dual-monitor workspaces design](../docs/superpowers/specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md)

## Before you start (once per machine)

- [ ] macOS **Displays have separate spaces** = **OFF**; log out/in if you changed it.
- [ ] **Accessibility** enabled for OmniWM.
- [ ] External connected, **lid open**. **System Settings → Displays:** arrange so spatial layout matches [OmniWM multi-monitor discussion](https://github.com/BarutSRB/OmniWM/discussions/81) (left/main expectations, etc.).

## Phase A — OmniWM Settings (single profile)

### Monitor pins (docked)

In **OmniWM → Settings** (workspace configuration / monitor assignment), bind:

| Workspace | Must appear on (when external present) |
|-----------|------------------------------------------|
| B | Built-in |
| M | Built-in |
| C | External |
| D | External |

- [ ] **B** → built-in display.
- [ ] **M** → built-in display.
- [ ] **C** → external display.
- [ ] **D** → external display.

### App Rules

In **Settings → App Rules**, add bundle-ID rules so strict apps map to **B**, **C**, **D**, **M** as you use them (browsers → B, IDE/terminals → C, mail/calendar → M, etc.).

- [ ] Rules exist for every app you care about on hotplug.
- [ ] Optional: after changing rules, test `omniwmctl rule apply --focused` on one window (requires IPC — see PHASE-B-IPC.md).

### Export backup

- [ ] **Reveal / export** `settings.json` from OmniWM; copy into this repo if you version dotfiles (OmniWM owns schema — do not hand-edit JSON for hotkeys).

## Acceptance tests (manual)

| # | Action | Pass criteria |
|---|--------|----------------|
| 1 | Docked, lid open | **C**/**D** on external; **B**/**M** on built-in (verify by focusing each workspace and watching which screen shows it). |
| 2 | Unplug external | No crash; **B**, **C**, **D**, **M** still exist; all usable on built-in; apps on sensible workspaces per rules. |
| 3 | Replug external | Mapping returns toward docked layout; if tiles glitch, **Option+Shift+B** (Balance) or switch workspace away/back once. |
| 4 | Hotkeys | **Option+hjkl** / **Option+Shift+hjkl** and letter workspace switches still work (migration regression). |

## If Phase A is not enough

If open windows stay on wrong workspaces after plug/unplug, read `omniwm/PHASE-B-IPC.md` and add local automation (IPC + debounced script).
```

- [x] **Step 2:** In `omniwm/README.md`, under **Dual-monitor operator notes**, append two bullets:

```markdown
- Step-by-step: [`HOTPLUG-CHECKLIST.md`](./HOTPLUG-CHECKLIST.md).
- Optional IPC automation: [`PHASE-B-IPC.md`](./PHASE-B-IPC.md).
```

- [x] **Step 3:** Commit from repo root:

```bash
cd /Users/bryceroberts/.config
git add omniwm/HOTPLUG-CHECKLIST.md omniwm/README.md
git commit -m "docs(omniwm): hotplug checklist for dual-monitor Phase A"
```

---

### Task 2: Phase B IPC runbook (optional automation)

**Files:**
- Create: `omniwm/PHASE-B-IPC.md`

- [x] **Step 1:** Create `omniwm/PHASE-B-IPC.md` with at least these sections and commands (adjust if your shell reports different paths; OmniWM ships `omniwmctl` inside the app bundle—use whichever is on your `PATH` after install).

**1. Enable IPC**

- OmniWM menu bar → enable **IPC** (creates socket + auth secret; see upstream IPC doc).

**2. Inspect state after layout change**

```bash
omniwmctl query displays
omniwmctl query workspaces --visible
omniwmctl query windows --visible
```

**3. Re-apply App Rules to stubborn windows**

After hotplug, rules may need re-evaluation. Examples from upstream:

```bash
# Focus a window, then:
omniwmctl rule apply --focused

# All windows of a process (replace PID):
omniwmctl rule apply --pid 12345
```

**4. Focus workspace by display name**

```bash
omniwmctl workspace focus-name C
```

(Display name must be unique among workspaces.)

**5. Debounced watcher (concept)**

- On **screen layout changed**, wait **1.0–2.0 s** (debounce) so macOS finishes rearranging displays.
- Then run a small script: for each **bundle ID** you care about, `omniwmctl query windows --bundle-id <id>` → for each window id, optionally `omniwmctl window navigate <id>` then `omniwmctl command move-to-workspace …` **or** prefer **`rule apply --pid`** if rules already encode target workspace.

**6. Optional Hammerspoon stub**

Document that `hs.screen.watcher.newWithCallback(function() … end):start()` can call the debounced shell script. Keep script paths **user-local** (e.g. `~/.config/omniwm/scripts/hotplug-apply-rules.sh`) — do not commit secrets; IPC auth file location is defined by OmniWM when IPC is enabled.

**7. Security**

- IPC is **local Unix socket** only; turn IPC **off** when not using automation.
- No network calls required for this flow.

- [x] **Step 2:** Optionally add executable `omniwm/scripts/hotplug-apply-rules.sh` that only runs `omniwmctl rule apply --focused` as a minimal safe default (user can expand). If you add it, `chmod +x` and document it from PHASE-B-IPC.md.

- [x] **Step 3:** Commit:

```bash
cd /Users/bryceroberts/.config
git add omniwm/PHASE-B-IPC.md omniwm/scripts/hotplug-apply-rules.sh 2>/dev/null; git add omniwm/PHASE-B-IPC.md
git commit -m "docs(omniwm): Phase B IPC runbook for hotplug rule reapply"
```

(If `hotplug-apply-rules.sh` was not created, commit only `PHASE-B-IPC.md`.)

---

## Plan self-review

| Spec section | Task covering it |
|--------------|-------------------|
| Goals 1–2 (mapping, laptop-only) | Task 1 checklist table + acceptance tests |
| Goal 3 (strict apps) | Task 1 App Rules + Task 2 `rule apply` |
| Goal 4 (IPC when needed) | Task 2 |
| Preconditions | Task 1 “Before you start” |
| Phase B components | Task 2 sections 1–6 |
| Documentation deliverables | Task 1–2 files + README link (Task 1) |

**Placeholder scan:** None intentional; optional script path is explicit.

---

## Execution handoff

Plan complete. Prefer **subagent-driven**: one subagent for **Task 1**, one for **Task 2** (parallel if possible), then a quick human skim of the two markdown files.
