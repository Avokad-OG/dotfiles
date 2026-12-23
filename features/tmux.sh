# shellcheck shell=bash disable=SC2034
# tmux and its plugin manager. The tracked config is linked in, and TPM is cloned
# into the plugin directory the config expects.
# DEPRECATED: Prefer using Rex instead of tmux.
feature_tmux_apt=(
  tmux
)

feature_tmux_brew=(
  tmux
)

feature_tmux_links=(
  ".config/tmux|$HOME/.config/tmux"
)

# Install the Tmux Plugin Manager without overwriting an existing path.
# The tmux configuration expects TPM at this exact location.
install_tpm() {
  local tpm_dir="$HOME/.config/tmux/plugins/tpm"
  local plugin_dir
  local tmp_dir

  if [[ -f "$tpm_dir/tpm" ]]; then
    log_ok "TPM already installed"
    return 0
  fi

  if [[ -e "$tpm_dir" || -L "$tpm_dir" ]]; then
    log_error "TPM path exists but is not a valid installation: $tpm_dir"
    return 1
  fi

  if ! command -v git >/dev/null 2>&1; then
    log_error "git is required to install TPM"
    return 1
  fi

  plugin_dir="$(dirname "$tpm_dir")"
  mkdir -p "$plugin_dir"
  tmp_dir="$(mktemp -d "$plugin_dir/.tpm-install.XXXXXX")"

  if ! git clone --depth=1 "$TPM_REPOSITORY" \
    "$tmp_dir/tpm"; then
    rm -rf "$tmp_dir"
    log_error "TPM installation failed"
    return 1
  fi

  if [[ -e "$tpm_dir" || -L "$tpm_dir" ]]; then
    rm -rf "$tmp_dir"
    log_error "TPM path appeared during installation: $tpm_dir"
    return 1
  fi

  if ! mv "$tmp_dir/tpm" "$tpm_dir"; then
    rm -rf "$tmp_dir"
    log_error "could not finalize TPM installation"
    return 1
  fi

  rm -rf "$tmp_dir"
  log_ok "TPM installed; press the tmux prefix followed by Shift-I to install plugins"
}

feature_tmux_steps=(
  install_tpm
)
