if command -v zoxide >/dev/null 2>&1; then
  if [[ -n "$BASH_VERSION" ]]; then
    eval "$(zoxide init bash)"
  elif [[ -n "$ZSH_VERSION" ]]; then
    eval "$(zoxide init zsh)"
  fi

  alias cd='z'
  alias zz='zi'
  alias zq='zoxide query'
  alias za='zoxide add'
  alias zr='zoxide remove'
fi
