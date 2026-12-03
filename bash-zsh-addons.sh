#!/usr/bin/env bash

if [[ -n "$BASH_VERSION" ]]; then
  RC_FILE="${HOME}/.bashrc"
elif [[ -n "$ZSH_VERSION" ]]; then
  RC_FILE="${HOME}/.zshrc"
fi

ID_LINE="# Dotfiles custom"

if ! grep -q "$ID_LINE" "$RC_FILE"; then
  echo "appending dotfiles customization to ${RC_FILE}"

  cat >>"$RC_FILE" <<'EOF'
  # Dotfiles custom

  # Eza aliases
  alias ls='eza -lh --group-directories-first --icons=auto'
  alias lsa='eza -alh --group-directories-first --icons=auto'
  alias lt='eza --tree --level=2 --long --icons --git'
  alias lta='lt -a'

  # Zoxide aliases
  if command -v zoxide >/dev/null 2>&1; then
    if [[ -n "$BASH_VERSION" ]]; then
      eval "$(zoxide init bash)"
    elif [[ -n "$ZSH_VERSION" ]]; then
      eval "$(zoxide init zsh)"
    fi
  fi

  alias cd='z'
  alias zz='zi'
  alias zq='zoxide query'
  alias za='zoxide add'
  alias zr='zoxide remove'

  # bat
  if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
    alias bat='batcat'
  fi

  # fd
  if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
    alias fd='fdfind'
  fi

  # fzf
  alias fnvim='nvim $(fzf)'
  alias fbat='bat $(fzf)'

  # for using ctrl-T/R
  if [[ -n "$BASH_VERSION" ]]; then
    # shellcheck source=/dev/null
    source <(fzf --bash)
  elif [[ -n "$ZSH_VERSION" ]]; then
    # shellcheck source=/dev/null
    source <(fzf --zsh)
  fi

  # fzf catppuccin
  export FZF_DEFAULT_OPTS=" \
  --color=bg+:#363A4F,bg:#24273A,spinner:#F4DBD6,hl:#ED8796 \
  --color=fg:#CAD3F5,header:#ED8796,info:#C6A0F6,pointer:#F4DBD6 \
  --color=marker:#B7BDF8,fg+:#CAD3F5,prompt:#C6A0F6,hl+:#ED8796 \
  --color=selected-bg:#494D64 \
  --color=border:#6E738D,label:#CAD3F5"

  # Git aliases
  alias gs='git status'
  alias ga='git add'
  alias gc='git commit -m'
  alias gp='git push'
  alias gl='git log --oneline --graph --decorate'
  alias gr='git reflog'
  alias gg='lazygit'
  alias gsw='git switch'

  # resets ls colors, foreces eza themes
  unset LS_COLORS
EOF
else
  echo "RC customization spotted in ${RC_FILE} --> skipping"
fi

exit 0
