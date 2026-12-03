# shellcheck shell=bash disable=SC2034
# Git tooling: the GitHub CLI, the two terminal helpers, the tracked git config
# they share, and the wrapper that keeps `gh`'s credentials out of that file.
feature_git_requires=()

feature_git_apt=(
  gh
  lazygit
  git-delta
)

feature_git_mason=()

feature_git_parsers=()

feature_git_links=(
  ".config/git/config|$HOME/.config/git/config"
)

# Append a one-line gh() wrapper to a shell rc so `gh auth login` and
# `gh auth setup-git` write git credentials into the untracked
# ~/.config/git/config.local (which the tracked ~/.config/git/config
# includes) instead of the tracked file. Idempotent.
setup_gh_rc() {
  local rc_file="$1"
  local line
  local added=0
  local -a lines

  lines=(
    '# dotfiles installer: keep gh git-credential writes in config.local'
    'gh() { GIT_CONFIG_GLOBAL="$HOME/.config/git/config.local" command gh "$@"; }'
  )

  if [[ ! -f "$rc_file" ]]; then
    : >"$rc_file"
    log_info "created $rc_file"
  fi

  for line in "${lines[@]}"; do
    if ! grep -qxF -- "$line" "$rc_file"; then
      printf '%s\n' "$line" >>"$rc_file"
      added=1
    fi
  done

  if ((added)); then
    log_ok "added gh wrapper to $rc_file"
  else
    log_skip "$rc_file already routes gh to config.local"
  fi
}

# Offer to log into GitHub now. When confirmed, run `gh auth login` with
# GIT_CONFIG_GLOBAL pointed at the untracked config.local so the credential
# helper lands there rather than in the tracked config. Safe when stdin is not
# a terminal: it skips instead of hanging.
prompt_gh_auth_login() {
  local answer

  if ! command -v gh >/dev/null 2>&1; then
    log_warn "gh is not installed; skipping gh auth login"
    return 0
  fi

  printf '\nWould you like to run `gh auth login` now? (y/N) '
  read -r answer || true
  case "$answer" in
  y | Y | yes | YES | Yes)
    GIT_CONFIG_GLOBAL="$HOME/.config/git/config.local" gh auth login
    ;;
  *)
    log_skip "skipping gh auth login"
    ;;
  esac
}

gh_setup_rc() { setup_gh_rc "$HOME/.bashrc"; }
gh_auth_login() { prompt_gh_auth_login; }

feature_git_steps=(
  gh_setup_rc
  gh_auth_login
)
