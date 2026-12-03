## !! This file is not to be run, but appened to .bashrc or .zshrc files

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

# install and configure bat themes
# mkdir -p "$(bat --config-dir)/themes"
#
# wget -P "$(bat --config-dir)/themes" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Latte.tmTheme
# wget -P "$(bat --config-dir)/themes" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Frappe.tmTheme
# wget -P "$(bat --config-dir)/themes" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Macchiato.tmTheme
# wget -P "$(bat --config-dir)/themes" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Mocha.tmTheme
#
# bat cache --build
#
# echo --theme="Catppuccin Mocha" > ~/.config/bat/config

# fzf
if command -v fzf >/dev/null 2>&1; then
  if [[ -n "$BASH_VERSION" ]]; then
    eval "$(fzf init bash)"
  elif [[ -n "$ZSH_VERSION" ]]; then
    eval "$(fzf init zsh)"
  fi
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
