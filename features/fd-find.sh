# shellcheck shell=bash disable=SC2034
# fd, packaged by Debian as fdfind.
feature_fd_find_apt=(
  fd-find
)

feature_fd_find_brew=(
  fd
)

fd_rc() {
  local rc_file="${1:-$(rc_default)}"
  append_rc_text fd-find "$rc_file" <<'EOF'
# Debian packages fd as fdfind.
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
  alias fd='fdfind'
fi
EOF
}

feature_fd_find_steps=(
  fd_rc
)
