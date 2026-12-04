# shellcheck shell=bash disable=SC2034
# fuzzy finder: ctrl-T, ctrl-R, the catppuccin palette and the two aliases.
feature_fzf_apt=(
  fzf
)

feature_fzf_brew=(
  fzf
)

fzf_rc() {
  local rc_file="${1:-$(rc_default)}"
  append_rc_text fzf "$rc_file" <<'EOF'
if command -v fzf >/dev/null 2>&1; then
  # ctrl-T and ctrl-R
  if [[ -n "$BASH_VERSION" ]]; then
    # shellcheck source=/dev/null
    source <(fzf --bash)
  elif [[ -n "$ZSH_VERSION" ]]; then
    # shellcheck source=/dev/null
    source <(fzf --zsh)
  fi

  # catppuccin
  export FZF_DEFAULT_OPTS=" \
    --color=bg+:#363A4F,bg:#24273A,spinner:#F4DBD6,hl:#ED8796 \
    --color=fg:#CAD3F5,header:#ED8796,info:#C6A0F6,pointer:#F4DBD6 \
    --color=marker:#B7BDF8,fg+:#CAD3F5,prompt:#C6A0F6,hl+:#ED8796 \
    --color=selected-bg:#494D64 \
    --color=border:#6E738D,label:#CAD3F5"

  alias fnvim='nvim $(fzf)'
  alias fbat='bat $(fzf)'
fi
EOF
}

feature_fzf_steps=(
  fzf_rc
)
