# shellcheck shell=bash disable=SC2034
# 1Password: the app and its CLI on macOS and Omarchy, plus the 1Password SSH
# agent socket in the shell rc so ssh uses the keys stored in 1Password.
#
# The app is a cask on macOS; Omarchy ships the app and the CLI in its own
# pacman repository, so both install through the normal package phase with no
# AUR helper.

feature_1password_cask=(
  1password
  1password-cli
)

feature_1password_pacman=(
  1password
  1password-cli
)

# The SSH agent socket differs per OS, and the macOS path contains a space.
# Resolve the path here but keep the leading $HOME literal in the snippet: the
# rc runs in future shells and must expand each machine's own home, not the
# one this installer ran under.
opassword_rc() {
  local rc_file="${1:-$(rc_default)}" content sock

  if is_macos; then
    sock='$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock'
  else
    sock='$HOME/.1password/agent.sock'
  fi

  content="$(cat <<'EOF'
# Use the 1Password SSH agent when its socket exists; without the guard an app
# that is not running (or has its agent off) would point ssh at nothing.
if [ -S "@SOCK@" ]; then
  export SSH_AUTH_SOCK="@SOCK@"
fi
EOF
)"

  printf '%s\n' "${content//@SOCK@/$sock}" | append_rc_text 1password "$rc_file"
}

feature_1password_steps=(
  opassword_rc
)
