# Standing Preferences

- **Global theme (`~/.config/theme`)**: When Bryce installs or starts using a new app, check if it can be themed to match `THEME` in `~/.config/theme/theme.conf`; add it to `~/.config/theme/theme` and `~/.config/theme/README.md` rather than hardcoding colors, then run `theme apply`.
- **Global sidebar & focus keys (`~/.config/keys`)**: When Bryce installs or starts using a new app that has sidebars or panes, automatically wire its sidebar toggle (`SIDEBAR_LEFT` / `SIDEBAR_RIGHT`) and focus navigation (`FOCUS_LEFT` / `FOCUS_RIGHT`) from `~/.config/keys/keys.conf` by adding a target in `~/.config/keys/keys` and `~/.config/keys/README.md`, then running `keys apply`.
