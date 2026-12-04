# shellcheck shell=bash disable=SC2034
# zoxide for cd, with its shell hook.
feature_zoxide_apt=(
  zoxide
)

feature_zoxide_brew=(
  zoxide
)

zoxide_rc() {
  local rc_file="${1:-$(rc_default)}"
  append_rc_text zoxide "$rc_file" <<'EOF'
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
EOF
}

feature_zoxide_steps=(
  zoxide_rc
)
