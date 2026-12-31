# dotfiles

My Mac setup: a scrolling window manager, two keys that do double duty, a Neovim set up for writing, and one command that changes the colors of everything.

<a href="https://bryceroberts13.github.io/projects/config-and-rice/"><img src="assets/tour.webp" width="100%" alt="A 45-second tour: a terminal carving a grain of rice in ASCII, Neovim, Yazi, btop, a browser, Spotify with a visualizer, and moving a window while zoomed out"></a>

**[Read the walkthrough](https://bryceroberts13.github.io/projects/config-and-rice/)**, which has this video at full quality and explains each part.

[What's in it](#whats-in-it) · [Screenshots](#screenshots) · [Install](#install) · [Keys](#keys) · [Themes](#themes) · [Things I wrote](#things-i-wrote)

## What's in it

| | App | Folder |
| --- | --- | --- |
| Windows and top bar | [OmniWM](https://github.com/BarutSRB/OmniWM) | [`omniwm`](omniwm) |
| Window outlines | [JankyBorders](https://github.com/FelixKratz/JankyBorders) | [`borders`](borders) |
| Keyboard | [Karabiner](https://karabiner-elements.pqrs.org/) | [`karabiner`](karabiner) |
| Terminal | [Ghostty](https://ghostty.org/) | [`ghostty`](ghostty) |
| Shell | zsh, [Powerlevel10k](https://github.com/romkatv/powerlevel10k), eza, zoxide | [`zsh`](zsh), [`p10k`](p10k) |
| Panes | [tmux](https://github.com/tmux/tmux) | [`tmux`](tmux) |
| Editor | [Neovim](https://neovim.io/), sometimes Cursor or Zed | [`nvim`](nvim), [`Cursor`](Cursor), [`zed`](zed) |
| Files | [Yazi](https://yazi-rs.github.io/) | [`yazi`](yazi) |
| System monitor | [btop](https://github.com/aristocratos/btop) | [`btop`](btop) |
| Music | Spotify with [Spicetify](https://spicetify.app/), and [cava](https://github.com/karlstav/cava) | [`spicetify`](spicetify), [`cava`](cava) |
| Colors for all of it | my own script | [`theme`](theme) |

<details>
<summary>Folders for things I no longer run</summary>

`aerospace`, `sketchybar`, `nix-darwin` and `fish` are from earlier setups. They're here in case they help someone, but I don't keep them working.

</details>

## Screenshots

| Terminal | Neovim |
| --- | --- |
| <img src="assets/terminal.jpg" alt="A new terminal carving a grain of rice out of ASCII characters"> | <img src="assets/neovim.jpg" alt="Neovim editing Markdown"> |
| **Yazi beside Neovim** | **btop** |
| <img src="assets/yazi.jpg" alt="Yazi previewing the wallpaper next to a Neovim window"> | <img src="assets/btop.jpg" alt="btop with the wallpaper showing through"> |
| **Spotify, a tmux clock and cava** | **Every window at once** |
| <img src="assets/spotify.jpg" alt="Spotify styled like a terminal, with a clock and a visualizer"> | <img src="assets/overview.jpg" alt="All workspaces zoomed out, one row each"> |

## Install

This is my own setup, so copying the parts you like will go better than installing all of it. Every folder goes in `~/.config` under the same name. Many of them read their colors from [`theme`](theme), so bring that one too.

To take everything on a new Mac:

**1. Install the apps.**

```bash
brew tap BarutSRB/tap && brew tap FelixKratz/formulae
brew install --cask omniwm ghostty karabiner-elements font-meslo-lg-nerd-font font-fira-code-nerd-font
brew install borders neovim tmux yazi btop cava eza zoxide fzf ripgrep fd \
  zsh-autosuggestions zsh-syntax-highlighting spicetify-cli rust
```

You also need [Oh My Zsh](https://ohmyz.sh/), Powerlevel10k as one of its themes, and [tpm](https://github.com/tmux-plugins/tpm) in `~/.config/tmux/plugins/tpm`.

**2. Clone it and swap in your home folder.** Some files need a full path, and right now that's mine.

```bash
git clone https://github.com/BryceRoberts13/dotfiles.git ~/dotfiles
cd ~/dotfiles
grep -rlI --exclude-dir=.git /Users/bryceroberts . | xargs sed -i '' "s#/Users/bryceroberts#$HOME#g"
```

**3. Link it.**

```bash
./bootstrap.sh
```

> [!WARNING]
> This replaces your whole `~/.config` with a link to this repo, and removes `~/.gitconfig`. Both are backed up first, to `~/.config.backup.<date>` and `~/.gitconfig.backup.<date>`. It also makes mpv open your videos.

**4. Finish by hand.** Set your name and email in [`git/config`](git/config), put any API keys in `zsh/secrets.zsh` (git ignores it), and allow OmniWM and Karabiner when macOS asks.

## Keys

Karabiner puts Option and Control where they're easy to reach.

| Key | Tapped | Held |
| --- | --- | --- |
| Tab | Tab | Option |
| Caps Lock | Escape | Control |
| Shift | starts an app shortcut | Shift |

**Windows**

| Keys | What it does |
| --- | --- |
| `option h` / `l` | go to the window on the left or right |
| `option b` / `n` / `m` / `v` | go to a workspace |
| `option o` | zoom out to every window |
| `option -` | narrower |
| `option =` | full width |
| `option i` | swap the workspaces in the bar for the app's menus |
| `option t` | start or pause a focus timer |

Add shift to the first two and the window comes with you.

**Apps:** tap shift, then a letter. `t` is Ghostty, `g` Cursor, `q` Chrome, `s` Spotify, `m` Messages, and `f` the Desktop folder.

## Themes

```bash
theme list              # see them all
theme set tokyo-night   # change every app
```

<img src="assets/themes.svg" width="100%" alt="The 16 themes, each shown with its background and accent colors">

Each one is a small file in [`theme/palettes`](theme/palettes). The script turns it into whatever format each app wants. `site` and `site-light` match [my website](https://bryceroberts13.github.io). [How it works, and how to add one](theme/README.md).

## Things I wrote

- **[`theme`](theme)** sets the colors and fonts everywhere from one file.
- **[`keys`](keys)** does the same for the shortcuts that open sidebars and move between panes.
- **[`carve.rs`](ghostty/carve.rs)** is the ASCII carving in each new terminal, in Rust.
- **[The OmniWM bar](omniwm/shell/widgets)** has the app's real menus, the next calendar event and a focus timer.
- **[`:MarkdownClean`](nvim/lua/config_1)** fixes text pasted into Neovim from a chatbot: it turns the math into `$ $` and strips invisible characters.
- **[`tmux-path-wrapper`](zsh/tmux-path-wrapper)** makes `tmux` go back to a session I already have before starting a new one.
- **[`spotify-keys`](spotify-keys)** sends the media keys to Spotify, never Apple Music.

## Notes

- This is a public copy of a private repo, so it has no history and can lag behind.
- `omniwm/shell` started as OmniWM's default bar and keeps its GPL-2.0 license.
- The wallpaper in the video is Apple's Golden Gate Sunset with the colors shifted toward purple. It isn't included.
- The colors are mostly [Catppuccin](https://catppuccin.com/).
