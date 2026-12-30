# mactop + Catppuccin (Mocha)

## Goal

Run [metaspartan/mactop](https://github.com/metaspartan/mactop) with colors aligned to the rest of this dotfiles stack (Catppuccin **Mocha**, same as btop and tmux).

## Constraints

- mactop only supports a two-color `theme.json`: `background` and `foreground` (hex or named). No per-widget palette.
- Theme path is fixed: `~/.mactop/theme.json` (outside XDG `~/.config`).

## Design

- Track `mactop/theme.json` in the repo with Mocha **base** (`#1e1e2e`) and **text** (`#cdd6f4`) from the [official palette](https://github.com/catppuccin/palette).
- Extend `bootstrap.sh` to `mkdir -p ~/.mactop` and symlink `theme.json` from the repo, matching other `link_home_file_to_config` calls.

## Verification

- `mactop -h` shows Theme File help; run `mactop` and confirm TUI uses dark base and light text.
- On a fresh machine after bootstrap, `~/.mactop/theme.json` is a symlink to the repo file.

## Out of scope

- Macchiato/Frappé/Latte variants (pick one; Mocha matches btop).
- shell alias wrapping `mactop` with `--foreground`/`--bg` (redundant once theme file exists).
