# OmniWM migration runbook

## References

- Design: [`docs/superpowers/specs/2026-04-12-omniwm-migration-design.md`](../docs/superpowers/specs/2026-04-12-omniwm-migration-design.md)
- Dual-monitor workspaces (hotplug): [`docs/superpowers/specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md`](../docs/superpowers/specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md)
- Dual-monitor implementation plan: [`docs/superpowers/plans/2026-04-12-omniwm-dual-monitor-workspaces-implementation.md`](../docs/superpowers/plans/2026-04-12-omniwm-dual-monitor-workspaces-implementation.md)
- Implementation plan: [`docs/superpowers/plans/2026-04-12-omniwm-migration-implementation.md`](../docs/superpowers/plans/2026-04-12-omniwm-migration-implementation.md)

## Install

```bash
brew tap BarutSRB/tap
brew install omniwm
```

OmniWM is a **Homebrew cask**; confirm the install with:

```bash
brew list --cask --versions omniwm
```

Expect `OmniWM.app` under `/Applications/` after a successful cask install.

Upstream docs: [OmniWM README](https://github.com/BarutSRB/OmniWM/blob/main/README.md).

## macOS prerequisites

- macOS **Sequoia 15+**.
- **System Settings → Desktop & Dock → Mission Control:** turn **Displays have separate spaces** **OFF**, then **log out and back in** if you changed it.
- Grant **Accessibility** to OmniWM when macOS prompts (required for window management).

## Workspaces B/C/D/M and App Rules

- **B** — browsers.
- **C** — coding (editors, terminals, dev tools).
- **D** — secondary work context (define in App Rules to match how you use it).
- **M** — managerial (calendar, mail, trackers, admin apps).

Set workspace names in **OmniWM Settings**. When docked, you can assign workspaces to specific monitors if that fits your flow. Use **App Rules** (bundle ID → workspace) to nudge apps onto the right workspace without fighting you on every launch.

## Dual-monitor operator notes

Target when **laptop lid is open** and **one external** is connected: **C** and **D** on the **external**; **B** and **M** on the **built-in**. When the cable is unplugged, the **same four letters** stay available on the **built-in** only. Configure monitor pins and App Rules in **OmniWM → Settings**, then export `settings.json`; full goals and optional IPC automation are in the [dual-monitor workspaces spec](../docs/superpowers/specs/2026-04-12-omniwm-dual-monitor-workspaces-design.md).

Upstream multi-monitor behavior and caveats: [OmniWM discussion #81](https://github.com/BarutSRB/OmniWM/discussions/81). Prefer **keyboard** (switch/move workspace) over **dragging tiled windows** between screens when layout looks wrong; try **Balance sizes** (`Option+Shift+B` if still on defaults) or switch workspace away and back once or twice before assuming a bug.

- Step-by-step: [`HOTPLUG-CHECKLIST.md`](./HOTPLUG-CHECKLIST.md).
- Optional IPC automation: [`PHASE-B-IPC.md`](./PHASE-B-IPC.md).

## Hotkeys

Do **not** hand-author `settings.json` in this repo. OmniWM owns the schema; configure in **OmniWM → Settings → Hotkeys** and align with the prior AeroSpace layout where it makes sense: **Option+hjkl** focus, **Option+Shift+hjkl** move, **Option+digit or letter** to switch workspace, **Option+Shift+digit or letter** to move the focused window. Decide deliberately how **Option+Tab** interacts with workspace back-and-forth so shortcuts do not collide. When satisfied, export or reveal settings from OmniWM; you may copy an export into this repo as a backup under a filename you choose.

## Retire AeroSpace

1. Quit the AeroSpace app.
2. Remove AeroSpace from **Login Items** (or equivalent) if present.
3. From this dotfiles checkout (e.g. `~/.config`), run:

   ```bash
   ./aerospace/unload-aerospace-profile-agent.sh
   ```

   This unloads the `com.bryceroberts.aerospace-profile` LaunchAgent when its plist exists.

4. Canonical repo config already has `start-at-login = false` in `aerospace/aerospace.base.toml` (regenerate `aerospace.toml` with `./aerospace/switch-aerospace-profile.sh` after pulls if you use the profile script).

## Troubleshooting

Use this section for **Homebrew** install failures, **Accessibility** or permission prompts that block tiling, and other errors observed on a specific machine. Note the macOS version, command output, and what you already tried so fixes stay reproducible.

- **`brew list --versions omniwm` prints nothing (exit 1)** — OmniWM is installed as a **cask**; use `brew list --cask --versions omniwm` or `brew info --cask omniwm` instead.
