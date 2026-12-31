# keys

One place decides the sidebar toggle, pane focus, and tab search keys everywhere: [keys.conf](keys.conf).

    keys                          # show the current bindings
    keys set SIDEBAR_LEFT cmd+opt+h   # change one and apply it everywhere
    keys apply                    # after editing keys.conf by hand
    keys apply --files-only       # write config files without calling macOS defaults

| Target | What it updates |
| --- | --- |
| macOS (`NSGlobalDomain`) | Moves "Hide Others" off `Cmd+Opt+H` (`@~^$h`) so macOS never hides your other apps |
| LibreWolf (via Karabiner) | Left sidebar (`Ctrl+Z`), focus left/right (`Shift+F6` / `F6`) |
| Chrome (via Karabiner) | Left sidebar is the vertical tabs, collapsed or expanded (`Cmd+Shift+L`; needs View > Show Tabs Vertically), right sidebar is Claude (`Cmd+E`), `TAB_SEARCH` opens Search Tabs (`Cmd+Shift+A`) |
| Cursor, Antigravity, VS Code | Left/right sidebar toggles and pane focus left/right (`!terminalFocus`) |
| T3 Code | Left/right sidebar toggles and pane focus left/right (`!terminalFocus`) |
| Ghostty, Alacritty | Left sidebar CSI sequence (`\e[999;204u`) for Neovim Neo-tree |
| Neovim | GUI left sidebar (`<D-M-h>`) and `<C-h>` / `<C-l>` (`TmuxNavigateLeft/Right`) |
| tmux | `@vim_navigator_mapping_left` and `@vim_navigator_mapping_right` |
| Spotify (`spicetify/Extensions/panes.js`) | Left/right sidebar toggles and focus left/right (re-run `spicetify/apply.sh` after changing) |
| Zed | Left/right dock toggles and pane focus left/right |
| Obsidian | Left/right sidebar toggles and split-pane focus left/right |

Don't edit `current.json`; it tracks the last applied chords so changing a binding cleanly replaces the old one.

**macOS "Hide Others":** `NSGlobalDomain` takes effect in each app the next time it launches. Apps configured through Karabiner (like LibreWolf) work immediately.
