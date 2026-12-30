# Bootstrap CI/CD Inspection

## Overview

The `.github/workflows/bootstrap.yml` workflow validates that `bootstrap.sh` works correctly on a fresh machine. It simulates the "Setup on a new machine" flow from the README.

---

## Triggers

| Event | Branches |
|-------|----------|
| Push | `main` |
| Pull request | Target `main` |

Runs on every push to main and every PR targeting main.

---

## What It Does (Step by Step)

### 1. Checkout

```yaml
- uses: actions/checkout@v4
```

Checks out the repo at the commit that triggered the workflow.

### 2. Run bootstrap in isolated HOME

```yaml
export HOME="$RUNNER_TEMP/bootstrap-test"
mkdir -p "$HOME"
cd "$GITHUB_WORKSPACE"
bash bootstrap.sh
```

**Key behavior:**
- Sets `HOME` to a temp directory (`$RUNNER_TEMP/bootstrap-test`) instead of the runner's real home
- Ensures the workflow doesn't touch the runner's actual config
- Runs `bootstrap.sh` from the repo root

**What `bootstrap.sh` does in this context:**
1. Backs up existing `$HOME/.config` (if any) → `~/.config.backup.YYYYMMDD`
2. Symlinks the repo into `$HOME/.config` (repo becomes `~/.config`)
3. Creates `~/.continue`, `~/.doppler`, etc. → symlinks to `~/.config/continue`, etc. (for apps that expect dot-dirs in home)
4. Creates `~/.p10k.zsh`, `~/.yarnrc`, `~/.vimrc` → symlinks to config files
5. If `~/.config/git/config` exists and `~/.gitconfig` exists: backs up and removes `~/.gitconfig` (XDG migration)

### 3. Verify symlinks

The workflow asserts:

| Check | Meaning |
|-------|---------|
| `~/.config` is a symlink | Repo is correctly linked as config dir |
| `~/.config` is accessible | Symlink resolves |
| For each of `continue`, `doppler`, `copilot`, `claude`, `gemini`, `vim`, `p10k`, `yarn`: if `~/.config/$name` exists, then `~/.$name` must be a symlink | Home dot-dirs are linked |
| If `~/.config/p10k/.p10k.zsh` exists, `~/.p10k.zsh` must be a symlink | p10k file symlink |
| If `~/.config/yarn/.yarnrc` exists, `~/.yarnrc` must be a symlink | yarn file symlink |
| If `~/.config/vim/vimrc` exists, `~/.vimrc` must be a symlink | vim file symlink |

---

## Matrix: Ubuntu + macOS

```yaml
strategy:
  matrix:
    os: [ubuntu-latest, macos-latest]
runs-on: ${{ matrix.os }}
```

The same workflow runs on both Ubuntu and macOS. Catches OS-specific issues (e.g. `ln -s` behavior, path differences).

---

## How This Maps to "New Machine" Setup

| README step | CI simulates |
|-------------|--------------|
| `git clone ... ~/config` | `actions/checkout` (repo at `$GITHUB_WORKSPACE`) |
| `cd ~/config` | `cd "$GITHUB_WORKSPACE"` |
| `./bootstrap.sh` | `bash bootstrap.sh` with `HOME` set to temp dir |

**Differences from real setup:**
- Real: clone to `~/config`, then run bootstrap. CI: repo is at `$GITHUB_WORKSPACE` (not `~/config`), and `bootstrap.sh` uses `$(dirname "$0")` so it uses the repo dir as `REPO_DIR`. Since checkout puts the repo at workspace root, `REPO_DIR` = workspace = effectively "wherever you cloned".
- Real: `$HOME` is your home. CI: `$HOME` is a temp dir, so no real home is modified.
- Real: you may have existing `~/.config`. CI: temp home is empty, so no backup happens (or a fresh dir is created).

---

## Second Job: `bootstrap-with-existing-config`

Tests the backup path and git migration that the main job doesn't exercise.

### Setup (before bootstrap)

- Creates fake `~/.config/old-app/settings` (marker to verify backup)
- Creates `~/.gitconfig` with test content

### Verification

- `~/.config.backup.YYYYMMDD` exists and contains `old-app/settings`
- `~/.config` is symlink to repo
- `~/.gitconfig.backup.YYYYMMDD` exists
- `~/.gitconfig` was removed (XDG migration)

---

## Gaps / Things Not Tested

1. **Clone location** – CI doesn't clone to `~/config`; it checks out to the default workspace. Bootstrap uses `dirname "$0"` so it should behave the same.
2. **Post-bootstrap usage** – No check that editors, terminals, etc. actually load the config.
3. **New config dirs** – Adding a new `link_home_to_config` target requires updating the workflow's verify step, or the check will be incomplete.

---

## Recommendations

1. **Keep workflow in sync with bootstrap.sh** – When adding `link_home_to_config` or `link_home_file_to_config`, add matching assertions in the workflow.
