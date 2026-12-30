# OmniWM dual-monitor workspaces and hotplug design

**Date:** 2026-04-12  
**Scope:** Define how OmniWM should manage **laptop built-in display + one external monitor** (lid open), how workspaces **B**, **C**, **D**, and **M** map to displays when docked vs laptop-only, how **strict app → workspace** behavior should apply **symmetrically** on plug and unplug, and what this repository documents versus what OmniWM implements.

**Parent context:** Extends [OmniWM migration design](./2026-04-12-omniwm-migration-design.md) (single profile, letter workspaces, no SketchyBar). Does not replace hotkey or AeroSpace retirement content there.

## Goals

1. **Dual-head (lid open, external connected):** OmniWM manages **both** displays. Workspaces **C** and **D** are bound to the **external** monitor; **B** and **M** are bound to the **built-in** display.
2. **Laptop-only (external disconnected, lid open):** The same four workspace **names** remain: **B**, **C**, **D**, **M**. All four exist on the **built-in** display only (no requirement to hide or merge **C**/**D** when a single screen is present).
3. **Strict app → workspace (symmetric):** After **unplug**, applications should land on the correct **named** workspaces per rules. After **plug-in**, the same level of strictness applies in the **reverse** direction (apps associated with external-pinned workspaces should end up on **C**/**D** on the external when that is technically achievable).
4. **IPC allowed when needed:** Phase B may enable OmniWM **IPC** and use **`omniwmctl`** (or equivalent documented IPC) for automation. IPC remains **optional** in Phase A and can be **disabled** when not in use. Automation must be **local-only** (no network dependency for correctness).

## Non-goals

- SketchyBar or other menu-bar stacks as part of the solution (consistent with migration non-goals).
- Perfect pixel-level tile restoration across hotplug; **one** manual **Balance** / workspace focus pass after topology change is an acceptable documented escape hatch if OmniWM glitches.
- Dragging tiled windows between monitors with the mouse as the **primary** remediation (OmniWM currently treats keyboard moves as the reliable path; see [Multi-Monitor Guide and Status](https://github.com/BarutSRB/OmniWM/discussions/81)).

## Preconditions (macOS and OmniWM)

- **Displays have separate spaces** = **OFF** (Mission Control), then **log out and back in** if that setting changed.
- **Accessibility** granted to OmniWM.
- **Display arrangement** in **System Settings → Displays** should follow upstream multi-monitor guidance so focus, workspace traversal, and mouse wrap behave predictably. The maintainer discussion recommends treating **spatial arrangement** (including which display is **main** in macOS) consistently with OmniWM expectations; **vertically stacked** monitors are supported with known **mouse warp** limitations ([issue #129](https://github.com/BarutSRB/OmniWM/issues/129)).

## Configuration model (Phase A — recommended first)

### Single profile

- One exported **`settings.json`** for both **laptop-only** and **docked** setups, matching the migration spec’s **“two physical setups, one binding set”** principle.
- **Monitor binding** is configured in **OmniWM → Settings** (workspace configuration / monitor assignment). Exports in this repo may show `workspaceConfigurations[].monitorAssignment` (schema is owned by OmniWM; field names follow the app, not this document).

### Workspace → display mapping (docked)

| Workspace | Role (semantic) | Display when external present |
|-----------|-----------------|-------------------------------|
| **B** | Browsers | Built-in |
| **C** | Coding (editors, terminals, dev tools) | External |
| **D** | As configured in repo (e.g. secondary work / docs); exact app mapping is implementation detail | External |
| **M** | Managerial (calendar, mail, admin) | Built-in |

### App Rules

- **Settings → App Rules:** map **bundle ID → workspace** for every application where strict placement matters (browsers → **B**, IDEs/terminals → **C**, mail/calendar → **M**, etc.). Rules for **D** are filled in during implementation from the actual app set.
- **Limitation (honest):** App Rules strongly influence **new** windows and normal launches. **Already-open** windows at the instant of plug/unplug may remain on the wrong workspace until moved; that gap motivates Phase B if it appears in testing.

## Phase B (conditional automation)

**Entry criterion:** After repeated **real** plug/unplug tests, **open** windows too often stay on the wrong workspace despite Phase A.

**Components:**

1. **IPC enabled** in OmniWM (menu bar), only when automation is active.
2. A **local listener** for display layout changes (specific tool is an implementation-plan decision: e.g. Hammerspoon screen watcher, or another **local** mechanism acceptable in this dotfiles repo). The listener must not require network access.
3. A **debounced** script that calls **`omniwmctl`** (or documented IPC) to **move** windows to the target workspaces after the display topology stabilizes. Debounce interval is chosen in the implementation plan (order of magnitude: sub-second to a few seconds).

**Security posture:** IPC and scripts run **only on the machine**; disable IPC when automation is not needed. No remote control or cloud dependency.

## Documentation deliverables (this repository)

1. **This spec** — canonical goals, phases, and acceptance tests.
2. **`omniwm/README.md`** — short **operator** notes: docked mapping (**C**/**D** external, **B**/**M** built-in), laptop-only behavior, link to discussion **#81**, reminder to use **keyboard** to move windows between monitor-bound workspaces, and **Balance** / workspace flip as documented escapes.
3. **Cross-link** from `2026-04-12-omniwm-migration-design.md` in the **Laptop vs docked** subsection to this spec.

## Acceptance tests

1. **Docked, lid open:** With the external connected and OmniWM running, **C** and **D** are associated with the **external** display; **B** and **M** with the **built-in**, per Settings export. Empty-workspace edge cases follow OmniWM’s current behavior (implementation verifies wording against the app).
2. **Unplug:** External removed; all four workspaces remain **named** and usable on the **built-in**; App Rules (and Phase B if enabled) place **strict** apps on the correct letters. **No crash**; no silent loss of workspace names.
3. **Replug:** Symmetric expectation to unplug: external-pinned workspaces and apps recover to the **docked** mapping within the limits of Phase A or B. If tiling glitches, **Balance** and/or switching workspace twice (per upstream maintainer guidance) restores layout without data loss.
4. **Regression:** Hotkeys and migration success criteria from the parent migration spec still hold (Option+hjkl, letter workspaces, export path).

## Risks and dependencies

- OmniWM **multi-monitor support is evolving** ([discussion #81](https://github.com/BarutSRB/OmniWM/discussions/81)); behavior may change across releases. This spec should be **re-tested** after OmniWM upgrades.
- **Phase B** depends on stable **IPC** contracts and **`omniwmctl`** capabilities at the time of implementation; if upstream changes commands, the plan adjusts.

## Next step

After this written spec is reviewed and approved in the repo workflow, create an **implementation plan** under `docs/superpowers/plans/` (monitor pins in Settings, App Rules table, plug/unplug test checklist, optional Phase B listener + script sketch, and verification steps). Use the **writing-plans** skill for that document.
