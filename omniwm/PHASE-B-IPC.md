# OmniWM Phase B — IPC & local automation

Optional automation when App Rules need re-evaluation after display topology changes (hotplug). Upstream reference: [OmniWM IPC & CLI](https://github.com/BarutSRB/OmniWM/blob/main/docs/IPC-CLI.md).

## Enable IPC

In OmniWM, turn **IPC** on from the menu bar (or equivalent Settings entry per upstream). That creates a **local Unix socket** and an auth secret; see the [IPC-CLI doc](https://github.com/BarutSRB/OmniWM/blob/main/docs/IPC-CLI.md) for paths and `omniwmctl` usage.

Ensure `omniwmctl` is on your `PATH` (OmniWM typically ships it inside the app bundle; adjust your shell profile if commands are not found).

## Inspect state

After a layout change (plug/unplug, resolution change), confirm what OmniWM sees:

```bash
omniwmctl query displays
omniwmctl query workspaces --visible
omniwmctl query windows --visible
```

Use this before re-applying rules or moving windows so you are acting on the current session.

## Re-apply rules

Rules may not re-run automatically for every window after hotplug. Re-apply them explicitly:

```bash
# Focus a window, then:
omniwmctl rule apply --focused

# All windows of one process (replace 12345 with a real PID from Activity Monitor or `ps`):
omniwmctl rule apply --pid 12345
```

Prefer `--focused` for a quick fix on one stubborn window; use `--pid` when every window of that app should pick up rules again.

## Focus workspace

Focus a workspace by its **display name** (must be unique among workspaces):

```bash
omniwmctl workspace focus-name C
```

## Global workspace next/prev (all monitors)

Built-in OmniWM `switchWorkspace.next` / `previous` cycle **within the current monitor**. For **Option+n / Option+p** cycling by configured workspace **number** across every display, use IPC `switch-workspace anywhere <n>` from a small script.

This repo ships **`omniwm/scripts/workspace-cycle-global.sh`** (install to `~/.config/omniwm/scripts/`). It sorts workspaces by `number`, finds `isCurrent`, wraps prev/next, then runs `omniwmctl command switch-workspace anywhere …`. Requires **jq** and **IPC on**.

**Practical:** Bind **Option+n** / **Option+p** in **Karabiner-Elements** (shell command calling that script with `next` / `prev`). Leave OmniWM’s `switchWorkspace.next` and `switchWorkspace.previous` **Unassigned** so keys are not handled twice.

## Debounced watcher (concept)

On **screen layout changed**, do **not** call `omniwmctl` immediately. macOS and OmniWM need a moment to settle.

1. Wait **1.0–2.0 seconds** (debounce) after the event.
2. Then run your script (for example, the minimal helper below, or a larger loop over bundle IDs / PIDs).

A longer debounce is safer on slow docks; tune to your hardware.

## Optional Hammerspoon: `hs.screen.watcher`

[Hammerspoon](https://www.hammerspoon.org/) can watch for screen layout changes and invoke a shell script after your debounce:

- Use `hs.screen.watcher.newWithCallback(function() … end):start()` (or equivalent) and from the callback schedule a **delayed** (1–2 s) call to your script.
- Keep script paths **user-local** — for this repo, see **`~/.config/omniwm/scripts/hotplug-apply-rules.sh`** (same path relative to this dotfiles checkout: `omniwm/scripts/hotplug-apply-rules.sh`).
- Do **not** commit IPC secrets; OmniWM defines where the auth material lives when IPC is enabled.

## Minimal hotplug helper script

This repo includes a tiny default you can call from Hammerspoon or `launchd` after your own debounce:

| Path (installed) | Path (in repo) |
|------------------|----------------|
| `~/.config/omniwm/scripts/hotplug-apply-rules.sh` | `omniwm/scripts/hotplug-apply-rules.sh` |
| `~/.config/omniwm/scripts/workspace-cycle-global.sh` | `omniwm/scripts/workspace-cycle-global.sh` |

It runs **`omniwmctl rule apply --focused` only** — expand locally if you need bundle-ID loops or `rule apply --pid`. The workspace-cycle script is separate; **chmod +x** after sync.

## Security

- IPC uses a **local Unix socket** only; there is **no network** requirement for this flow.
- Turn **IPC off** when you are not using automation, to reduce exposure on shared machines.
- Treat the IPC auth secret like local credentials; do not paste it into shared configs or commits.
