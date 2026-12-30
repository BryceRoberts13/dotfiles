# SketchyBar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add versioned SketchyBar config under `sketchybar/`, with portable AeroSpace workspace script, sensible defaults, and documented menu-bar hide; install/run via Homebrew.

**Architecture:** `sketchybarrc` sets bar + defaults + items; `plugins/*.sh` are WM-agnostic; `wm/aerospace.sh` is the only AeroSpace touchpoint. Workspace label uses **polling** (`update_freq`) so `aerospace.toml` stays unchanged.

**Tech Stack:** SketchyBar CLI, `/bin/bash` + `/bin/sh`, `pmset`, `osascript` (volume fallback), `aerospace` CLI (optional).

---

### Task 1: Directory and `sketchybarrc`

**Files:**

- Create: `sketchybar/sketchybarrc`
- Create: `sketchybar/plugins/.gitkeep` (optional; omit if plugins exist)

- [x] **Step 1: Add `sketchybar/sketchybarrc`**

Create executable not required for sketchybarrc on macOS if invoked as bash script — ensure `#!/bin/bash` first line.

Content:

```bash
#!/bin/bash
# SketchyBar entrypoint. CONFIG_DIR is set by SketchyBar when sourcing; fall back for manual runs.
export CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
PLUGIN_DIR="$CONFIG_DIR/plugins"
WM_DIR="$CONFIG_DIR/wm"

##### Bar #####
sketchybar --bar position=top height=36 blur_radius=30 color=0xcc1e1e2e sticky=on padding_left=12 padding_right=12

##### Defaults (macOS system fonts — no Nerd Font dependency) #####
default=(
  padding_left=6
  padding_right=6
  icon.font="Helvetica Neue:Bold:13.0"
  label.font="Helvetica Neue:Semibold:13.0"
  icon.color=0xffcdd6f4
  label.color=0xffcdd6f4
  background.height=28
)
sketchybar --default "${default[@]}"

##### Left: AeroSpace workspace (WM seam) #####
sketchybar --add item aerospace_workspace left \
  --set aerospace_workspace \
    icon.drawing=off \
    label="—" \
    label.padding_left=8 \
    update_freq=2 \
    script="$WM_DIR/aerospace.sh"

##### Center: focused app #####
sketchybar --add item front_app center \
  --set front_app icon.drawing=off \
    script="$PLUGIN_DIR/front_app.sh" \
  --subscribe front_app front_app_switched

##### Right: clock, battery, volume #####
sketchybar --add item clock right \
  --set clock update_freq=10 icon.drawing=off script="$PLUGIN_DIR/clock.sh"

sketchybar --add item battery right \
  --set battery update_freq=120 icon.drawing=off script="$PLUGIN_DIR/battery.sh" \
  --subscribe battery system_woke power_source_change

sketchybar --add item volume right \
  --set volume icon.drawing=off script="$PLUGIN_DIR/volume.sh" \
  --subscribe volume volume_change

sketchybar --update
```

- [x] **Step 2: Syntax check**

Run: `bash -n sketchybar/sketchybarrc`  
Expected: exit 0

---

### Task 2: Plugins

**Files:**

- Create: `sketchybar/plugins/clock.sh`
- Create: `sketchybar/plugins/battery.sh`
- Create: `sketchybar/plugins/volume.sh`
- Create: `sketchybar/plugins/front_app.sh`

All plugin scripts: `chmod +x`.

- [x] **Step 1: `clock.sh`**

```sh
#!/bin/sh
sketchybar --set "$NAME" label="$(date '+%a %d %b  %H:%M')"
```

- [x] **Step 2: `battery.sh`**

```sh
#!/bin/sh
PERCENTAGE="$(pmset -g batt 2>/dev/null | grep -Eo '[0-9]+%' | head -1 | tr -d '%')"
CHARGING="$(pmset -g batt 2>/dev/null | grep -i 'AC Power')"

if [ -z "$PERCENTAGE" ]; then
  sketchybar --set "$NAME" label="?"
  exit 0
fi

LABEL="${PERCENTAGE}%"
if [ -n "$CHARGING" ]; then
  LABEL="⚡${LABEL}"
fi
sketchybar --set "$NAME" label="$LABEL"
```

- [x] **Step 3: `volume.sh`**

```sh
#!/bin/sh
if [ "$SENDER" = "volume_change" ] && [ -n "$INFO" ]; then
  sketchybar --set "$NAME" label="${INFO}%"
  exit 0
fi
VOL="$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)"
if [ -z "$VOL" ]; then
  sketchybar --set "$NAME" label="—"
else
  sketchybar --set "$NAME" label="${VOL}%"
fi
```

- [x] **Step 4: `front_app.sh`**

```sh
#!/bin/sh
if [ "$SENDER" = "front_app_switched" ] && [ -n "$INFO" ]; then
  sketchybar --set "$NAME" label="$INFO"
  exit 0
fi
APP="$(osascript -e 'tell application "System Events" to get name of first application process whose frontmost is true' 2>/dev/null)"
sketchybar --set "$NAME" label="${APP:-…}"
```

- [x] **Step 5: `bash -n` does not apply to sh-only; run `sh -n` on each**

Run: `for f in sketchybar/plugins/*.sh; do sh -n "$f" || exit 1; done`  
Expected: exit 0

---

### Task 3: AeroSpace WM seam

**Files:**

- Create: `sketchybar/wm/aerospace.sh`

- [x] **Step 1: Add `aerospace.sh`**

```sh
#!/bin/sh
# AeroSpace-only. Swap tiling WM → replace this file + sketchybar item script path.
if ! command -v aerospace >/dev/null 2>&1; then
  sketchybar --set "$NAME" label="—"
  exit 0
fi

WS="$(aerospace list-workspaces --focused 2>/dev/null | head -1 | tr -d '\r')"
if [ -z "$WS" ]; then
  sketchybar --set "$NAME" label="—"
else
  sketchybar --set "$NAME" label="$WS"
fi
exit 0
```

- [x] **Step 2: `sh -n sketchybar/wm/aerospace.sh`**

Expected: exit 0

---

### Task 4: Install and verify (human or agent on macOS)

- [ ] **Step 1: Install** *(agent run hit SIGTERM; run locally: `brew install sketchybar`)*

Run: `brew install sketchybar`  
Expected: formula installs without error.

- [ ] **Step 2: Service**

Run: `brew services start sketchybar`  
Expected: service starts; menu bar shows SketchyBar after login reload if needed.

- [ ] **Step 3: Reload config**

Run: `sketchybar --reload`  
Expected: no error; workspace label updates when AeroSpace runs.

---

### Task 5: Commit

- [x] **Commit**

```bash
git add docs/superpowers/specs/2026-04-06-sketchybar-design.md \
        docs/superpowers/plans/2026-04-06-sketchybar.md \
        sketchybar/
git commit -m "feat(sketchybar): add bar config with AeroSpace workspace seam"
```

---

## Plan self-review (spec coverage)

| Spec section | Task |
|--------------|------|
| Goals / layout | Task 1–3 |
| Stock menu bar (documented) | Spec file + optional README (omit unless user wants) |
| Error handling in WM seam | Task 3 |
| Brew / service | Task 4 |

No placeholder steps; scripts are complete in plan.
