#!/usr/bin/env bash
# Raspberry Pi OS 64-bit (Debian Trixie) installer: installs nvim, tmux,
# unzip and development tools, then symlinks the user dotfiles in this repo.
#
# Idempotent: safe to run repeatedly; existing files are never overwritten.
# Usage: ./install-pi.sh
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

CPU_ARCHITECTURE="arm64"

is_raspberry_pi_os() {
  local os_id
  local codename

  [[ "$(uname -m)" == "aarch64" ]] || return 1
  [[ -r /etc/os-release ]] || return 1

  # shellcheck disable=SC1091
  . /etc/os-release
  os_id="${ID:-}"
  codename="${VERSION_CODENAME:-}"

  [[ "$codename" == "trixie" ]] &&
    [[ "$os_id" == "debian" || "$os_id" == "raspbian" ]]
}

main() {
  if ! is_raspberry_pi_os; then
    log_error "install-pi.sh requires Raspberry Pi OS 64-bit (Trixie/aarch64)"
    exit 1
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
  install_tpm


  append_rc_block shell/dotnet.bash "$HOME/.bashrc"
  append_rc_block shell/luarocks.bash "$HOME/.bashrc"
  append_rc_block shell/gh.bash "$HOME/.bashrc"
  prompt_gh_auth_login

  log_ok "done"
  log_info "PATH exports for the .NET SDK, luacheck and nvim are in ~/.bashrc: open a new shell (or run: source ~/.bashrc) to use them"
  log_info "the first nvim launch bootstraps lazy.nvim and installs the Mason tools listed in nvim's mason.lua config"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
