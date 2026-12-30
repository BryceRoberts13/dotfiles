# OmniWM migration design (from AeroSpace)

**Date:** 2026-04-12  
**Scope:** Run OmniWM as the primary tiling window manager, retire AeroSpace from daily use, align keyboard workflow with the existing AeroSpace config, and support laptop-only vs laptop-plus-external-monitor without changing shortcuts.

## Goals

1. **OmniWM works** — Install and launch OmniWM reliably (Homebrew and/or source checkout per preference), satisfy macOS prerequisites, confirm basic tiling and stability.
2. **Retire AeroSpace** — Disable AeroSpace start-at-login, quit the app, and remove or disable automation that exists only for AeroSpace (for example the aerospace profile LaunchAgent) so nothing keeps rewriting or reloading AeroSpace config.
3. **Hotkey parity** — Defaults in OmniWM favor Option + arrow keys; this setup instead targets **Option + hjkl** for focus/move (and related chords) to match `aerospace.base.toml`, plus workspace and fullscreen chords as close as is practical.
4. **Letter workspaces** — Named workspaces whose identifiers match the letters in use (for example **B**, **C**, **D**, **M**, and other letters as needed). **Option+letter** switches workspace; **Option+Shift+letter** moves the focused window, mirroring AeroSpace.
5. **Two physical setups, one binding set** — The same `settings.json` (or a deliberate import pair only if later required) drives behavior for **laptop only** and **laptop + external monitor**. No SketchyBar dependency.

## Preconditions (OmniWM)

- macOS **15+** (Sequoia).
- **System Settings → Desktop & Dock → Mission Control:** **Displays have separate spaces** = **OFF**, then **log out and back in** if that value changed.
- Grant **Accessibility** to OmniWM when prompted.
- Optional later: enable **IPC** from the menu bar if `omniwmctl` or automation is desired (IPC is off by default).

Reference: [OmniWM README](https://github.com/BarutSRB/OmniWM/blob/main/README.md).

## Installation strategy

| Path | Use when |
|------|----------|
| **Homebrew** (`brew tap BarutSRB/tap`, `brew install omniwm`) | Fast path to a signed, notarized build; validate daily driver quickly. |
| **Source** (`git clone`, `make build` / `make verify`) | Contributing to OmniWM or needing a non-release build; requires Swift 6.2+, Zig 0.15.2, Ghostty `libghostty.a` per upstream docs. |
| **Hybrid** | Brew binary for use + clone elsewhere for reading `docs/` and optional builds. |

**Recommendation:** Start with **Homebrew** (or hybrid); add source only if needed.

## Configuration storage

- OmniWM persists editable settings in **`~/.config/omniwm/settings.json`** (full canonical export includes hotkeys and monitor-related fields).
- Workflow: after initial tuning in **Settings → Hotkeys** (and workspace definitions), **reveal/export** settings and optionally track a copy under this dotfiles repo for review and backup. OmniWM owns the schema; treat exports as data, not hand-authored from scratch unless following upstream docs.

## Hotkey parity (from `aerospace/aerospace.base.toml`)

| AeroSpace | OmniWM direction |
|-----------|------------------|
| **Option + hjkl** — focus | Rebind OmniWM focus actions from arrows to **hjkl**. |
| **Option + Shift + hjkl** — move window | Same rebinding pattern. |
| **Option + 1–9**, **Option + letters** — workspace | Bind **switch to workspace** for each defined workspace name (letters and any numeric names in use). |
| **Option + Shift + 1–9**, **Option + Shift + letters** — move node to workspace | Bind **move window to workspace** for the same set. |
| **Ctrl + Option + hjkl** — `join-with` | No one-to-one guarantee; OmniWM’s Niri/Dwindle model differs. Treat as **phase 2** after core navigation works: map to the closest actions (column/window consume, expel, or layout toggles) per [README](https://github.com/BarutSRB/OmniWM/blob/main/README.md) and in-app descriptions. |
| **Option + Tab** — workspace back-and-forth | OmniWM documents **Ctrl + Option + Tab** for previous workspace (back-and-forth). **Option + Tab** may conflict with other defaults (for example focus previous window in Niri). **Choose one binding** and avoid macOS ambiguity where possible. |
| **Cmd + Option + f** — fullscreen | Rebind from OmniWM’s default fullscreen shortcut if desired. |
| **Option + Shift + ;** — AeroSpace service mode | Approximate with **command palette** and related UI shortcuts; not identical. |

## Workspaces: names, roles, and monitor pins

### Naming

- Use **short single-letter names** (and digits if still wanted) so chords stay mnemonic and match muscle memory from AeroSpace.

### Semantic groups (user preference)

Monitor pinning is **optional** per workspace via OmniWM’s **`assignedMonitorPoint`** (see [ARCHITECTURE.md](https://github.com/BarutSRB/OmniWM/blob/main/docs/ARCHITECTURE.md) — `WorkspaceDescriptor`: `name`, optional `assignedMonitorPoint`). **Which physical display** (built-in vs external) hosts each letter is set once in Settings or in exported JSON when docked layout is stable.

| Workspace | Role |
|-----------|------|
| **B** | Browser-related windows |
| **C** | Coding-related windows |
| **D** | Secondary work / docs (as you define in App Rules) |
| **M** | Managerial / admin tasks |
| Other letters | As needed; can remain **unassigned** to a monitor so OmniWM places them flexibly. |

**App rules (complement):** Use **Settings → App Rules** to nudge browsers toward **B**, IDEs/terminals toward **C**, mail/calendar/docs toward **M**, so tiling behavior matches intent even when a window is spawned on the “wrong” workspace.

### Laptop vs docked

- **Single profile first:** One `settings.json` with all letters and pins for **B**, **C**, **D**, **M** (and others if assigned). Same keyboard shortcuts in both setups.
- **Dock/undock:** After assigning monitors, run a **real unplug/replug test**; OmniWM reconciles topology across displays. If single-profile behavior is unsatisfactory, a **second phase** can introduce two exports (laptop vs docked) and a small manual or scripted import—same escape hatch as `aerospace.base.toml` + docked fragment today.
- **Dual-monitor workspace and hotplug goals** (built-in + one external, strict app placement, optional IPC phase): see [OmniWM dual-monitor workspaces design](./2026-04-12-omniwm-dual-monitor-workspaces-design.md).

## Disabling AeroSpace

1. Set **`start-at-login = false`** in the canonical AeroSpace source (`aerospace/aerospace.base.toml`), regenerate `aerospace.toml` if the profile script is still used, or edit the generated file once if no longer regenerating.
2. **Quit** AeroSpace and remove it from **Login Items** if present.
3. If **`com.bryceroberts.aerospace-profile`** LaunchAgent is installed: **`launchctl unload`** the agent and optionally remove the plist from `~/Library/LaunchAgents/` so display changes do not keep merging AeroSpace-only config.
4. Optionally **`brew uninstall`** AeroSpace later; not required on day one if a rollback window is useful.

## Non-goals (this migration)

- SketchyBar integration or WM seam scripts.
- Perfect **join-with** parity in v1.
- Maintaining AeroSpace and OmniWM simultaneously as co-primary WMs beyond a short test window.

## Success criteria

- OmniWM starts at login (or manual launch, per preference), tiles windows, and survives common dock/undock.
- AeroSpace does not start automatically; profile LaunchAgent does not fight the new setup.
- **Option+hjkl** and **Option+Shift+hjkl** behave as primary navigation; **Option+letter** / **Option+Shift+letter** switch/move for defined letter workspaces including **B**, **C**, **D**, **M** with semantic pins and app rules as configured.
- `settings.json` is exportable and optionally versioned from this repo.

## Implementation plan (next step)

After this spec is approved, create a dated implementation plan under `docs/superpowers/plans/` (install order, first-launch checklist, hotkey export steps, AeroSpace disable order, optional dotfiles symlink or copy for `settings.json`, and verification commands).
