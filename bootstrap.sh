#!/bin/bash
# Clone this repo to ~/config (or wherever), then run:
#   ./bootstrap.sh
# Backs up existing .config, then symlinks repo into ~/.config

set -e
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_DIR="$HOME/.config"

# Backup existing
[ -d "$CONFIG_DIR" ] && mv "$CONFIG_DIR" "${CONFIG_DIR}.backup.$(date +%Y%m%d)"

# Symlink entire dir (repo IS .config)
ln -s "$REPO_DIR" "$CONFIG_DIR"

# Symlink home dot-dirs to .config (so ~/.continue etc. still work)
link_home_to_config() {
  local name="$1"
  local config_path="$CONFIG_DIR/$name"
  local home_path="$HOME/.$name"
  if [[ -e "$config_path" ]] && [[ ! -e "$home_path" ]]; then
    ln -s "$config_path" "$home_path"
  fi
}

link_home_file_to_config() {
  local home_file="$1"
  local config_file="$2"
  if [[ -f "$CONFIG_DIR/$config_file" ]] && [[ ! -e "$home_file" ]]; then
    ln -sf "$CONFIG_DIR/$config_file" "$home_file"
  fi
}

link_home_to_config continue
link_home_to_config doppler
link_home_to_config copilot
link_home_to_config claude
link_home_to_config gemini
link_home_to_config vim
link_home_to_config p10k
link_home_to_config yarn
link_home_file_to_config "$HOME/.zshenv" "zsh/.zshenv"
link_home_file_to_config "$HOME/.zprofile" "zsh/.zprofile"
link_home_file_to_config "$HOME/.zshrc" "zsh/.zshrc"
link_home_file_to_config "$HOME/.p10k.zsh" "p10k/.p10k.zsh"
link_home_file_to_config "$HOME/.yarnrc" "yarn/.yarnrc"
link_home_file_to_config "$HOME/.vimrc" "vim/vimrc"
link_home_file_to_config "$HOME/.opencode.json" "opencode/opencode.json"

# mactop: Catppuccin theme (metaspartan/mactop reads ~/.mactop/theme.json)
if [[ -f "$CONFIG_DIR/mactop/theme.json" ]]; then
  mkdir -p "$HOME/.mactop"
  ln -sf "$CONFIG_DIR/mactop/theme.json" "$HOME/.mactop/theme.json"
fi

# tmux: PATH shim (attach main → any → new main); must precede Homebrew on PATH
mkdir -p "$HOME/.local/bin"
if [[ -f "$CONFIG_DIR/zsh/tmux-path-wrapper" ]]; then
  chmod +x "$CONFIG_DIR/zsh/tmux-path-wrapper"
  ln -sf "$CONFIG_DIR/zsh/tmux-path-wrapper" "$HOME/.local/bin/tmux"
fi
if [[ -f "$CONFIG_DIR/zsh/cursor-agent-tmux" ]]; then
  chmod +x "$CONFIG_DIR/zsh/cursor-agent-tmux"
  ln -sf "$CONFIG_DIR/zsh/cursor-agent-tmux" "$HOME/.local/bin/cursor-agent-tmux"
fi

# mpv: tiny Launch Services wrapper so opening a movie runs Homebrew mpv
if [[ -x "$CONFIG_DIR/mpv/set-default-video-player.sh" ]]; then
  chmod +x "$CONFIG_DIR/mpv/Mpv.app/Contents/MacOS/droplet" \
    "$CONFIG_DIR/mpv/set-default-video-player.sh"
  "$CONFIG_DIR/mpv/set-default-video-player.sh" || true
fi

# One theme for everything: theme/theme.conf (`theme set <name>` changes it)
if [[ -x "$CONFIG_DIR/theme/theme" ]]; then
  ln -sf "$CONFIG_DIR/theme/theme" "$HOME/.local/bin/theme"
  "$CONFIG_DIR/theme/theme" apply --files-only || true
fi

# One place for sidebar and pane focus keys: keys/keys.conf (`keys set <NAME> <chord>`)
if [[ -x "$CONFIG_DIR/keys/keys" ]]; then
  ln -sf "$CONFIG_DIR/keys/keys" "$HOME/.local/bin/keys"
  "$CONFIG_DIR/keys/keys" apply --files-only || true
fi

# Ghostty: animated 3D ASCII startup header + quiet login banner (macOS)
if [[ "$(uname -s)" == "Darwin" ]] && [[ -f "$CONFIG_DIR/ghostty/carve.rs" ]] && command -v rustc >/dev/null 2>&1; then
  if rustc -O -o "$CONFIG_DIR/ghostty/ghostty-carve" "$CONFIG_DIR/ghostty/carve.rs" 2>/dev/null; then
    ln -sf "$CONFIG_DIR/ghostty/ghostty-carve" "$HOME/.local/bin/ghostty-carve"
  fi
fi
touch "$HOME/.hushlogin"

# Git: use XDG. Remove legacy ~/.gitconfig if config exists in repo
if [[ -f "$CONFIG_DIR/git/config" ]] && [[ -f "$HOME/.gitconfig" ]]; then
  cp "$HOME/.gitconfig" "${HOME}/.gitconfig.backup.$(date +%Y%m%d)"
  rm -f "$HOME/.gitconfig"
fi

# Alternative: Copy (if you want to modify locally without affecting repo)
# cp -r "$REPO_DIR" "$CONFIG_DIR"
