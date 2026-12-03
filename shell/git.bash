alias gs='git status'
alias ga='git add'
alias gc='git commit -m'
alias gp='git push'
alias gl='git log --oneline --graph --decorate'
alias gr='git reflog'
alias gsw='git switch'

if command -v lazygit >/dev/null 2>&1; then
  alias gg='lazygit'
fi
