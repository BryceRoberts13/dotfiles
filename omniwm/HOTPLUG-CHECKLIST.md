# OmniWM hotplug checklist (built-in + one external)

Spec: [Dual-monitor workspaces design](../docs/superpowers/specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md)

## Before you start (once per machine)

- [ ] macOS **Displays have separate spaces** = **OFF**; log out/in if you changed it.
- [ ] **Accessibility** enabled for OmniWM.
- [ ] External connected, **lid open**. **System Settings → Displays:** arrange so spatial layout matches [OmniWM multi-monitor discussion](https://github.com/BarutSRB/OmniWM/discussions/81) (left/main expectations, etc.).

## Phase A — OmniWM Settings (single profile)

**Where to click:** Use the **OmniWM icon in the macOS menu bar** (top right). That menu lists **Settings** and **App Rules** as separate items—open **App Rules** from there (it is not only buried inside Settings). Workspaces and monitor-related options are under **Settings**; exact sidebar labels follow your OmniWM version (look for workspaces / keyboard / layout sections).

**External display:** Plug in the monitor **before** assigning workspaces to it, or OmniWM may only offer one screen.

### Monitor pins (docked)

In **OmniWM menu bar → Settings**, find the **workspace** configuration for each letter (display name **B**, **C**, **D**, **M**) and set **which monitor** that workspace uses when two displays are present (`monitorAssignment` in exported JSON). Bind:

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

From **OmniWM menu bar → App Rules** (or **Settings → App Rules** if your build nests it there), add rules so strict apps map to **B**, **C**, **D**, **M** as you use them (browsers → B, IDE/terminals → C, mail/calendar → M, etc.). Use **Assign to Workspace** (per [OmniWM README](https://github.com/BarutSRB/OmniWM/blob/main/README.md#app-rules))—your export may currently list only **minimum size** per app; add assignment if those rows do not yet move apps to a letter workspace.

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
