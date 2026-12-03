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
