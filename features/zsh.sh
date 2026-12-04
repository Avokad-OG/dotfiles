# shellcheck shell=bash disable=SC2034
# The zsh plugin set on macOS. Starship is the prompt; these two add inline
# completion hints and syntax highlighting, and both are sourced from the prefix
# Homebrew installed them into.
#
# The prefix is resolved here, at install time, and baked into the snippet: asking
# Homebrew on every shell start costs a process launch for a path that cannot
# change without a reinstall. Order matters and follows upstream's guidance —
# syntax highlighting is sourced last.

feature_zsh_brew=(
  zsh-autosuggestions
  zsh-syntax-highlighting
)

feature_zsh_steps=(
  zsh_rc
)

# --- steps --------------------------------------------------------------------

zsh_rc() {
  local rc_file="${1:-$(rc_default)}" brew prefix content

  if ! brew="$(brew_path)"; then
    log_warn "brew was not found; the zsh plugins are not configured"
    return 0
  fi

  prefix="$("$brew" --prefix)"

  content="$(cat <<'EOF'
if [[ -r "@PREFIX@/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]]; then
  source "@PREFIX@/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi

if [[ -r "@PREFIX@/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
  source "@PREFIX@/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi
EOF
)"

  printf '%s\n' "${content//@PREFIX@/$prefix}" | append_rc_text zsh "$rc_file"
}
