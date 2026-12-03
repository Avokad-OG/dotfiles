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

feature_git_rc=(
  "shell/gh.bash|$HOME/.bashrc"
  "shell/git.bash|$HOME/.bashrc"
)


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

gh_auth_login() { prompt_gh_auth_login; }

feature_git_steps=(
  gh_auth_login
)
