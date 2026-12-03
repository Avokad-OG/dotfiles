# Non-login shells (new tmux panes, subshells) read only this file, so the PATH
# export has to come before the init line.
export PATH="$PATH:$HOME/.local/bin"

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi
