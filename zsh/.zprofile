
# Setting PATH for Python 3.12
# The original version is saved in .zprofile.pysave
PATH="/Library/Frameworks/Python.framework/Versions/3.12/bin:${PATH}"
export PATH
eval "$(/opt/homebrew/bin/brew shellenv)"
# Prefer ~/.local/bin before Homebrew (e.g. tmux wrapper — real binary is /opt/homebrew/bin/tmux).
export PATH="$HOME/.local/bin:$PATH"
