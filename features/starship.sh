# shellcheck shell=bash disable=SC2034
# Starship as the bash prompt: one static binary from the official release into
# ~/.local/bin, the tracked config linked in, and a marked init block in
# ~/.bashrc so new shells pick it up.
#
# The release is used instead of Ubuntu's package because that build is 1.22.1
# while upstream is 1.27.0, and it depends on three icon-font packages the Nerd
# Font already covers.

feature_starship_requires=()

feature_starship_apt=()

feature_starship_mason=()

feature_starship_parsers=()

feature_starship_links=(
  ".config/starship.toml|$HOME/.config/starship.toml"
)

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

# Non-login shells (new tmux panes, subshells) read only .bashrc, so the PATH
# export has to come before the init line.
starship_rc() {
  local bashrc="$HOME/.bashrc" line added=0
  local -a block=(
    '# Starship prompt -- added by the dotfiles installer'
    "export PATH=\"\$PATH:$HOME/.local/bin\""
    'eval "$(starship init bash)"'
  )

  [[ -f "$bashrc" ]] || : >"$bashrc"

  for line in "${block[@]}"; do
    if ! grep -qxF -- "$line" "$bashrc"; then
      printf '%s\n' "$line" >>"$bashrc"
      added=1
    fi
  done

  if ((added)); then
    log_ok "starship enabled in $bashrc; open a new shell to see it"
  else
    log_skip "starship already enabled in $bashrc"
  fi
}

feature_starship_steps=(
  starship_install
  starship_rc
)
