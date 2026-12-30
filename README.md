# Config

My dotfiles and configuration files. Covers Cursor, Antigravity, Neovim, Alacritty, tmux, Karabiner, Zed, and more.

## Setup on a new machine

```bash
git clone https://github.com/BryceRoberts13/dotfiles.git ~/dotfiles
cd ~/dotfiles
./bootstrap.sh
```

This backs up any existing `~/.config` and symlinks this repo to `~/.config`.

## What's included

- **Editors**: Cursor, Antigravity, Neovim, Zed, VS Code
- **Terminal**: Alacritty, tmux, fish, [Yazi](https://yazi-rs.github.io/) (file manager; **Chafa** image previews — no Überzug++; see `docs/superpowers/specs/2026-04-11-yazi-alacritty-chafa-design.md`)
- **System**: Karabiner (keyboard), workspaces
- **Tools**: ruff, latexmk, marimo, mpv (opening a video in Finder or Yazi plays it with mpv; see `mpv/`)

## Updating

Config lives in `~/.config` (this repo). To sync changes:

```bash
cd ~/.config
git add .
git commit -m "Update config"
git push
```

## Excluded (via .gitignore)

Editor history, caches, workspace storage, API keys, and large binaries are not tracked. Apps will recreate these on first run.

## Notes

- This is a public snapshot of a private repo, so the history starts here.
- `git/config` has no name or email. Set your own.
- `omniwm/shell` is [OmniWM](https://github.com/OmniNull/OmniWM)'s default shell with small changes, under its GPL-2.0 license.
- The write-up is at [bryceroberts13.github.io](https://bryceroberts13.github.io/projects/config-and-rice).
