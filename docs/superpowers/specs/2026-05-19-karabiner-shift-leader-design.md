# Karabiner shift leader + window management toggle design

**Date:** 2026-05-19  
**Scope:** Restore shift-leader window snap bindings (jk/kl/jh/jl/kh and single h/j/k/l halves) and make window management easy to turn on/off without losing other shift-leader shortcuts.

## Goals

1. **Window snap back** — Shift leader + simultaneous jk/kl/jl/jh/kh and single h/j/k/l half-screen bindings work again (macOS Option+Command arrow shortcuts).
2. **Toggle window management** — Two Karabiner complex-mod rules on the same profile; enable exactly one at a time.
3. **Toggle shift leader entirely** — Keep profile switch: Default = no shift leader; Shift Leader = shift-leader rules available.
4. **No caps/tab changes** — Leave existing per-profile caps and tab behavior untouched.

## Profiles

| Profile | Shift leader | Notes |
|---------|--------------|-------|
| **Default** | Off | Cmd+Q hide, OmniWM Option+n/p, caps→option, rcmd+hjkl arrows |
| **Shift Leader** | On (via complex mods below) | Renamed from "Tester"; `selected: true` |

Switch profiles in Karabiner-Elements → Profiles when shift leader should be fully off.

## Complex modification rules (Shift Leader profile only)

Mutually exclusive — enable one, disable the other.

| Rule | `enabled` default | Contents |
|------|-------------------|----------|
| **Shift Leader (+ window management)** | `true` | Full rule from `workspaces/shift_leader.json`: tap shift, quarters (jk/kl/jl/jh/kh), halves (h/j/k/l), apps, desktops, workspace scripts |
| **Shift Leader (core — apps & desktops, no window snap)** | `false` | Previous inline rule: tap shift, apps/desktops/F-chords; h/j/k/l only deactivate leader (no snap) |

Toggle in Karabiner-Elements → Complex Modifications → checkboxes on the Shift Leader profile.

## Source of truth

- **Window-management variant:** `workspaces/shift_leader.json` — edit here, then re-merge into `karabiner/karabiner.json` WM rule (or re-run merge script if added later).
- **Core variant:** lives only in `karabiner/karabiner.json` today.

## Window bindings (WM rule)

| Chord | Action |
|-------|--------|
| jk | Maximize (Option+Command+F) |
| kl | Top right quarter |
| jl | Lower right quarter |
| jh | Lower left quarter |
| kh | Top left quarter |
| h | Left half |
| j | Bottom half |
| k | Top half |
| l | Right half |

## Toggle workflows

1. **Shift leader off** → select **Default** profile.
2. **Shift leader on, no window snap** → **Shift Leader** profile; enable **core** rule, disable **(+ window management)** rule.
3. **Shift leader on, with window snap** → **Shift Leader** profile; enable **(+ window management)** rule, disable **core** rule.

## Out of scope

- Caps lock / tab / home-row-mod changes between profiles.
- Build script to auto-sync `shift_leader.json` → `karabiner.json` (optional future improvement).
- CLI profile switch script.

## Implementation

Applied in `karabiner/karabiner.json`:

- Renamed profile **Tester** → **Shift Leader**.
- Replaced single shift-leader rule with two rules (WM from `shift_leader.json`, core from prior inline config).
- WM rule `enabled: true`; core rule `enabled: false`.
