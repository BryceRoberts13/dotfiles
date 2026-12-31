# theme

One setting decides the colors and fonts everywhere: `THEME` in [theme.conf](theme.conf).

    theme set site        # change it and apply it everywhere
    theme apply           # after editing theme.conf by hand
    theme list

| App | How it gets the colors |
| --- | --- |
| Ghostty, Alacritty, tmux, Borders, SketchyBar | include a file from `generated/` |
| imsg-tui, imsg-mcp | watch `current.json` and change while open |
| Neovim, ghostty-carve | read `current.json` when they start |
| herdr | `theme` writes a marked block in its config and reloads it |
| btop, cava, Yazi, mactop, Zen, LibreWolf, Spotify, Obsidian | `theme` writes their color file |
| OmniWM bar | `theme` writes `omniwm/shell/themes/my-theme.luau`, which it watches |
| T3 Code | `theme` writes `~/.t3/userdata/themes/my-theme.json`, which it watches |
| Helium, Chrome | `theme` builds a browser theme in `browser/` |
| Cursor, Antigravity, VS Code, Zed | `theme` changes the theme name in their settings |

Don't edit `current.json` or `generated/`; they get overwritten.

**Helium and Chrome** need setting up once: open the extensions page, turn on Developer mode, click
"Load unpacked", and pick `browser/helium` or `browser/chrome` here (Cmd+Shift+G lets you paste the path).
After that, a theme change shows up when the browser restarts.

**T3 Code** needs "My theme" picked once in Settings → Appearance. After that it follows along while open.

**Zen** and **LibreWolf** need a restart. **Spotify** is left alone while it's open; `theme spotify` restarts it with the new colors.

`site` is my website's look: its colors, IBM Plex Mono, and EB Garamond for reading. `site-light` is the
lights-on version. The numbers come from `src/styles/site.css` in the website repo and are copied by hand,
so a change there needs a change in `palettes/site.json`.

**Adding a theme:** copy `palettes/site.json` and change the colors and fonts.

- `custom` says no app ships this theme, so its colors get written into each one.
- `catppuccin` and `editors` name the Catppuccin theme it replaces: Mocha for dark, Latte for light.
- `fonts`: `mono` is required. `text` is for reading. `editor`, `editor-terminal`, `ghostty` and `alacritty` are optional.
- `extras` names a folder in `extras/` with extra CSS for Obsidian, Spotify, Zen or T3 Code (`t3code.css`).

`base/` holds the untouched Catppuccin 3.19.0 files for Cursor and VS Code. Refresh them if the extension updates.
New Mac: `brew install --cask font-blex-mono-nerd-font font-eb-garamond`.
