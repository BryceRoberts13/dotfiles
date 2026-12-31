# Live animated 3D ASCII header for fresh Ghostty shells (runs before p10k instant prompt)
[[ -f "$HOME/.config/ghostty/carve.zsh" ]] && source "$HOME/.config/ghostty/carve.zsh" && _ghostty_carve_first

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$HOME/.oh-my-zsh"
[[ -f "$HOME/.config/zsh/secrets.zsh" ]] && source "$HOME/.config/zsh/secrets.zsh"

# Parley (MIT) OpenAI-compatible API — used by opencode / OpenAI SDK clients
# API key: set OPENAI_API_KEY in ~/.config/zsh/secrets.zsh (gitignored)
export OPENAI_BASE_URL="https://parley.api.mit.edu/v1"

ZSH_THEME="powerlevel10k/powerlevel10k"

plugins=(git)

ZSH_COMPDUMP="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-${ZSH_VERSION}"

source $ZSH/oh-my-zsh.sh

# history setup
HISTFILE=$HOME/.zhistory
SAVEHIST=1000
HISTSIZE=999
setopt share_history
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_verify

# completion using arrow keys (based on history)
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ---- Eza (better ls) -----

alias ls="eza --icons=always"

# ---- Zoxide (better cd) ----
eval "$(zoxide init zsh)"

# tmux: use ~/.local/bin/tmux (must precede Homebrew on PATH — see ~/.zprofile).
alias cd="z"

alias vim="nvim"
alias vi="nvim"
alias oldvim="vim"
export EDITOR="nvim"
export VISUAL="nvim"

alias nvim-chad="NVIM_APPNAME=NvChad nvim"
alias nvim-astro="NVIM_APPNAME=AstroNvim nvim"
alias nvim-kickstart="NVIM_APPNAME=kickstart nvim"

function nvims() {
  items=("default" "NvChad" "AstroNvim" "kickstart")
  config=$(printf "%s\n" "${items[@]}" | fzf --prompt=" Neovim Config  " --height=~50% --layout=reverse --border --exit-0)
  if [[ -z $config ]]; then
    echo "Nothing selected"
    return 0
  elif [[ $config == "default" ]]; then
    config=""
  fi
  NVIM_APPNAME=$config nvim $@
}

bindkey -s ^a "nvims\n"

TERM=xterm-256color

. "$HOME/.local/bin/env"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

alias tm='task-master'
export PATH="/usr/local/anaconda3/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# Added by Antigravity
export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# Cmd+Backspace / Cmd+Delete → kill whole line (Alacritty sends ESC [ wlk1 ~)
[[ -f ~/.config/zsh/cmd-line-kill.zsh ]] && source ~/.config/zsh/cmd-line-kill.zsh

# Added by Antigravity IDE
export PATH="/Users/bryceroberts/.antigravity-ide/antigravity-ide/bin:$PATH"

# Start live Ghostty header animation (stops cleanly on first command / resize / Ctrl-L)
(( $+functions[_ghostty_carve_init] )) && _ghostty_carve_init
