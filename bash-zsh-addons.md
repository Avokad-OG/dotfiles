# .bashrc and .zshrc addons

```bash
# Eza aliases
alias ls='eza -lh --group-directories-first --icons=auto'
alias ls='eza -alh --group-directories-first --icons=auto'
alias lt='eza --tree --level=2 --long --icons --git'
alias lta='lt -a'

# Zoxide aliases
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

alias cd='z'
alias zz='zi'
alias zq='zoxide query'
alias za='zoxide add'
alias zr='zoxide remove'

if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi

# Git aliases
alias gs='git status'
alias ga='git add'
alias gc='git commit -m'
alias gp='git push'
alias gl='git log --oneline --graph --decorate'
alias gr='git reflog'
alias gg='lazygit'
alias gsw='git switch'

# zshrc
alias zs='nvim ~/.zshrc'
alias szs='source ~/.zshrc'
```
