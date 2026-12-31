# Live animated 3D ASCII carving header for fresh interactive Ghostty shells.
# Ported from bryceroberts13.github.io and themed via ~/.config/theme/current.json.
#
# Usage in ~/.zshrc:
#   1. Near the top (before p10k instant prompt):
#        [[ -f "$HOME/.config/ghostty/carve.zsh" ]] && source "$HOME/.config/ghostty/carve.zsh" && _ghostty_carve_first
#   2. Near the bottom (after p10k / oh-my-zsh):
#        (( $+functions[_ghostty_carve_init] )) && _ghostty_carve_init

carve() {
  local bin="$HOME/.local/bin/ghostty-carve"
  if [[ ! -x $bin ]]; then
    print -u2 "ghostty-carve not found at $bin"
    return 1
  fi
  "$bin" "$@"
}

_ghostty_carve_first() {
  typeset -gi _GC_ACTIVE=0 _GC_STARTED=0 _GC_FD=0 _GC_TTY_FD=0 _GC_PID=0 _GC_IDX=0 _GC_COLS=0 _GC_LINES=0 _GC_WRAPPED_CLEAR=0
  [[ -o interactive && -t 0 && -t 1 ]] || return 0
  [[ $TERM_PROGRAM == ghostty || -n $GHOSTTY_RESOURCES_DIR ]] || return 0
  [[ -z $TMUX && -z $NVIM && -z $GHOSTTY_CARVE_DISABLE && -z $GHOSTTY_CARVE_SHOWN ]] || return 0
  [[ -x $HOME/.local/bin/ghostty-carve ]] || return 0

  # Ghostty on macOS spawns the PTY at a tiny placeholder size (e.g. 33x12)
  # for ~30-50ms before AppKit / tiling WMs (OmniWM) apply the real window size.
  # Wait briefly for layout to settle so we render cleanly at the final dimensions.
  local -i cols=${COLUMNS:-0} lines=${LINES:-0}
  if (( cols < 44 || lines < 18 )); then
    zmodload zsh/zselect 2>/dev/null
    local -i tries=0
    local stty_sz
    while (( (cols < 44 || lines < 18) && tries < 10 )); do
      if (( $+builtins[zselect] )); then
        zselect -t 2 2>/dev/null
      else
        sleep 0.02
      fi
      stty_sz=$(stty size 2>/dev/null)
      if [[ $stty_sz == <->\ <-> ]]; then
        lines=${stty_sz%% *}
        cols=${stty_sz##* }
      else
        cols=${COLUMNS:-0}
        lines=${LINES:-0}
      fi
      (( tries++ ))
    done
  fi
  (( cols >= 44 && lines >= 18 )) || return 0

  # Advance persistent sculpture rotation index (10 carvings)
  local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}"
  local idx_file="$cache_dir/ghostty-carve-index"
  local -i idx=0
  if [[ -r $idx_file ]]; then
    IFS= read -r idx < "$idx_file" 2>/dev/null || idx=0
  fi
  idx=$(( idx % 10 ))
  _GC_IDX=$idx
  [[ -d $cache_dir ]] || mkdir -p "$cache_dir" 2>/dev/null
  print -r -- $(( (idx + 1) % 10 )) >| "$idx_file" 2>/dev/null

  _GC_COLS=$cols
  _GC_LINES=$lines
  {
    zmodload zsh/system && (( $+builtins[sysopen] )) && {
      { [[ -w $TTY ]] && sysopen -o cloexec -wu _GC_TTY_FD -- "$TTY"; } ||
      { [[ -w /dev/tty ]] && sysopen -o cloexec -wu _GC_TTY_FD -- /dev/tty; }
    }
  } 2>/dev/null || exec {_GC_TTY_FD}>&1
  ZSH_VERSION="$ZSH_VERSION" "$HOME/.local/bin/ghostty-carve" --first --index $_GC_IDX --cols $_GC_COLS --rows $_GC_LINES
  export GHOSTTY_CARVE_SHOWN=1
  _GC_ACTIVE=1
}

_ghostty_carve_stop() {
  if (( _GC_FD > 0 )); then
    zle -F "$_GC_FD" 2>/dev/null
    exec {_GC_FD}<&- 2>/dev/null
    _GC_FD=0
  fi
  if (( _GC_TTY_FD > 0 )); then
    exec {_GC_TTY_FD}>&- 2>/dev/null
    _GC_TTY_FD=0
  fi
  if (( _GC_PID > 0 && _GC_PID != $$ )); then
    kill -TERM "$_GC_PID" 2>/dev/null
    _GC_PID=0
  fi
  _GC_ACTIVE=0
  precmd_functions=(${precmd_functions:#_ghostty_carve_precmd})
  preexec_functions=(${preexec_functions:#_ghostty_carve_preexec})
  zshexit_functions=(${zshexit_functions:#_ghostty_carve_stop})
  if (( _GC_WRAPPED_CLEAR )); then
    if [[ -n $_GC_ORIG_CLEAR ]]; then
      eval "$_GC_ORIG_CLEAR" 2>/dev/null
    else
      zle -A .clear-screen clear-screen 2>/dev/null
    fi
    _GC_WRAPPED_CLEAR=0
  fi
}

_ghostty_carve_clear_screen() {
  _ghostty_carve_stop
  zle clear-screen
}

_ghostty_carve_tick() {
  local fd=$1
  if (( ! _GC_ACTIVE || COLUMNS != _GC_COLS || LINES != _GC_LINES )) || [[ $BUFFER == *$'\n'* ]]; then
    _ghostty_carve_stop
    return
  fi
  local frame=""
  if ! IFS= read -r -t 0.05 -u "$fd" frame; then
    _ghostty_carve_stop
    return
  fi
  [[ -n $frame ]] && (( _GC_TTY_FD > 0 )) && { print -rn -u "$_GC_TTY_FD" -- "$frame"; } 2>/dev/null
}

_ghostty_carve_precmd() {
  if (( ! _GC_ACTIVE )); then
    _ghostty_carve_stop
    return
  fi
  if (( _GC_STARTED )); then
    # Second prompt (e.g. empty Enter or Ctrl-C): freeze cleanly in scrollback
    _ghostty_carve_stop
    return
  fi
  _GC_STARTED=1
  if (( COLUMNS != _GC_COLS || LINES != _GC_LINES )); then
    # OmniWM resized the window while the shell was starting. Draw the header again at the new size.
    if (( COLUMNS < 44 || LINES < 18 )); then
      _ghostty_carve_stop
      return
    fi
    _GC_COLS=$COLUMNS
    _GC_LINES=$LINES
    print -n '\e[H\e[2J'
    ZSH_VERSION="$ZSH_VERSION" "$HOME/.local/bin/ghostty-carve" --first --index $_GC_IDX --cols $_GC_COLS --rows $_GC_LINES
  fi
  exec {_GC_FD}< <("$HOME/.local/bin/ghostty-carve" --stream --index $_GC_IDX --cols $_GC_COLS --rows $_GC_LINES)
  if ! IFS= read -r -t 0.5 -u "$_GC_FD" _GC_PID 2>/dev/null || (( _GC_PID <= 0 )); then
    _ghostty_carve_stop
    return
  fi
  zle -F "$_GC_FD" _ghostty_carve_tick
}

_ghostty_carve_preexec() {
  _ghostty_carve_stop
}

_ghostty_carve_init() {
  (( _GC_ACTIVE )) || return 0
  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _ghostty_carve_precmd
  add-zsh-hook preexec _ghostty_carve_preexec
  add-zsh-hook zshexit _ghostty_carve_stop

  # Wrap Ctrl-L (clear-screen) while active so clearing never collides with row 1
  if [[ -z $_GC_WRAPPED_CLEAR || $_GC_WRAPPED_CLEAR -eq 0 ]]; then
    typeset -g _GC_ORIG_CLEAR=""
    _GC_ORIG_CLEAR=$(zle -lL clear-screen 2>/dev/null)
    zle -N clear-screen _ghostty_carve_clear_screen
    _GC_WRAPPED_CLEAR=1
  fi
}
