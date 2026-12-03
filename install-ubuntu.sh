#!/usr/bin/env bash
# Ubuntu / Debian (apt-based) installer: installs the user tools and dotfiles
# used by this repository. No keyd/hypr or other /etc changes are performed.
#
# Idempotent: safe to run repeatedly; existing files are never overwritten.
# Usage: ./install-ubuntu.sh
set -euo pipefail
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

# Assign CPU architecture or exit
if ! CPU_ARCHITECTURE="$(cpu_architecture)"; then
  exit 1
fi

main() {
  # --check validates the feature manifest and prints the resolved footprint
  # without touching the machine.
  if [[ "${1:-}" == "--check" ]]; then
    apply_profile regular check
    exit 0
  fi

  prepare_sudo
  install_apt_packages \
    build-essential curl git gh unzip lazygit git-delta fontconfig xz-utils luarocks \
    "lua${LUA_VERSION}" "liblua${LUA_VERSION}-dev" nodejs npm python3-venv tmux
  install_dotnet
  install_luacheck
  install_nerd_font
  install_nvim

  link_common_dotfiles
  # Starship is the Ubuntu prompt; link its tracked config before
  # setup_starship runs so the fresh prompt already has a style.
  link "$DOTFILES_DIR/.config/starship.toml" \
    "$HOME/.config/starship.toml"
  install_tpm


  append_rc_block shell/dotnet.bash "$HOME/.bashrc"
  append_rc_block shell/luarocks.bash "$HOME/.bashrc"
  setup_starship
  append_rc_block shell/gh.bash "$HOME/.bashrc"
  prompt_gh_auth_login

  log_ok "done"
  log_info "PATH exports for the .NET SDK, luacheck and nvim are in ~/.bashrc: open a new shell (or run: source ~/.bashrc) to use them"
  log_info "the first nvim launch bootstraps lazy.nvim and installs the Mason tools listed in nvim's mason.lua config"
  log_info "client-side: use a Nerd Font in your terminal for LazyVim icons"
  log_info "Starship is the bash prompt; its style comes from the tracked .config/starship.toml, so edit the repo file to change it"
}

# Enable the Starship prompt in ~/.bashrc by invoking the setup script.
setup_starship() {
  local setup="$DOTFILES_DIR/setup-starship-ubuntu.sh"

  if [[ ! -f "$setup" ]]; then
    log_error "starship setup script not found: $setup"
    return 1
  fi

  log_info "configuring Starship in ~/.bashrc"
  bash "$setup"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
