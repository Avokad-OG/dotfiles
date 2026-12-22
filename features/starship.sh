# shellcheck shell=bash disable=SC2034
# Starship as the shell prompt on both platforms: one static binary from the
# official release into ~/.local/bin on the Debian family, Homebrew on macOS, the
# tracked config linked in, and a marked init block in the platform's rc file
# (bash on Linux, zsh on macOS) so new shells pick it up.
#
# The release is used instead of Ubuntu's package because that build is 1.22.1
# while upstream is 1.27.0, and it depends on three icon-font packages the Nerd
# Font already covers.

feature_starship_brew=(
  starship
)

feature_starship_pacman=(
  starship
)

# On Omarchy the prompt config is the rendered theme file, not the repo's static
# config, so the repo file is not linked there.
if ! is_omarchy; then
  feature_starship_links=(
    ".config/starship.toml|$HOME/.config/starship.toml"
  )
fi

# --- steps --------------------------------------------------------------------

starship_bin() {
  [[ -x "$HOME/.local/bin/starship" ]] && printf '%s\n' "$HOME/.local/bin/starship"
}

# Upstream ships a glibc build for x86_64 and only a musl build for aarch64.
starship_asset() {
  case "${CPU_ARCHITECTURE:-}" in
  x86_64) printf 'starship-x86_64-unknown-linux-gnu.tar.gz\n' ;;
  arm64) printf 'starship-aarch64-unknown-linux-musl.tar.gz\n' ;;
  *)
    log_error "no starship release asset for ${CPU_ARCHITECTURE:-unknown architecture}"
    return 1
    ;;
  esac
}

starship_install() {
  # Homebrew owns this on macOS, so the download would shadow a managed install.
  if is_macos; then
    log_skip "starship comes from Homebrew on macOS"
    return 0
  fi

  # Omarchy packages it as well.
  if is_omarchy; then
    log_skip "starship comes from the Omarchy package"
    return 0
  fi

  local asset tmp_dir

  if starship_bin >/dev/null; then
    log_ok "starship already installed ($(starship_bin))"
    return 0
  fi

  asset="$(starship_asset)" || return 1
  log_info "starship: downloading into $HOME/.local/bin"
  tmp_dir="$(mktemp -d)"

  if ! run_quietly curl -fsSL "${STARSHIP_URL:-https://github.com/starship/starship/releases/latest/download/$asset}" \
    -o "$tmp_dir/starship.tar.gz" ||
    ! run_quietly tar -xzf "$tmp_dir/starship.tar.gz" -C "$tmp_dir"; then
    rm -rf "$tmp_dir"
    log_error "could not download or unpack $asset"
    return 1
  fi

  if ! run_quietly mkdir -p "$HOME/.local/bin" ||
    ! run_quietly mv "$tmp_dir/starship" "$HOME/.local/bin/starship"; then
    rm -rf "$tmp_dir"
    log_error "could not install starship into $HOME/.local/bin"
    return 1
  fi

  chmod +x "$HOME/.local/bin/starship"
  rm -rf "$tmp_dir"

  if ! starship_bin >/dev/null; then
    log_error "starship did not install to $HOME/.local/bin"
    return 1
  fi

  log_ok "starship installed ($(starship_bin))"
}

# One snippet, written into whichever rc file the platform gives it: bash on the
# Debian family, zsh on macOS. The init line is the only part that differs.
starship_rc() {
  local rc_file="${1:-$(rc_default)}" shell content

  # Omarchy's bash rc already initialises starship; a second init would set the
  # prompt twice.
  if is_omarchy; then
    log_skip "Omarchy's bash rc already initialises starship"
    return 0
  fi

  case "$rc_file" in
  *.zshrc) shell="zsh" ;;
  *) shell="bash" ;;
  esac

  content="$(cat <<'EOF'
# Non-login shells (new tmux panes, subshells) read only this file, so the PATH
# export has to come before the init line.
export PATH="$PATH:$HOME/.local/bin"

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init @SHELL@)"
fi
EOF
)"

  printf '%s\n' "${content//@SHELL@/$shell}" | append_rc_text starship "$rc_file"
}

feature_starship_steps=(
  starship_install
  starship_rc
)
