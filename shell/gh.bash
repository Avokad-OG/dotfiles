# Keep gh's git-credential writes in the untracked file the tracked git config
# includes, instead of rewriting the tracked one.
gh() { GIT_CONFIG_GLOBAL="$HOME/.config/git/config.local" command gh "$@"; }
