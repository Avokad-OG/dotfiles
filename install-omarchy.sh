#!/usr/bin/env bash
# Omarchy (Arch-based) installer: the editor and the prompt from this repository,
# through pacman. One profile — `omarchy` — because Omarchy already owns the rest
# of the desktop and seeds those configs itself.
#
# Everything installed is declared in manifest.sh. Flag parsing, profile validation
# and the phases live in lib.sh; this file names the default profile. No writes
# outside $HOME except pacman packages, and sudo is requested only when a package
# is actually missing.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-omarchy.sh [--profile omarchy] [--no-bootstrap] [--check]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

# The platform's package phase: pacman, called once with every package the profile
# names. Only the missing packages are attempted and nothing is upgraded.
install_pacman_packages() {
  local pkg
  local -a to_install=()

  for pkg in "$@"; do
    if pacman -Q -- "$pkg" >/dev/null 2>&1; then
      log_ok "$pkg already installed"
    else
      to_install+=("$pkg")
    fi
  done

  if ((${#to_install[@]} == 0)); then
    log_skip "all pacman packages already installed; nothing to do"
    return 0
  fi

  ((${#SUDO[@]})) || prepare_sudo
  log_info "installing pacman packages: ${to_install[*]}"
  run_quietly "${SUDO[@]}" pacman -S --noconfirm --needed -- "${to_install[@]}"
}

# The hook apply_profile calls for its package phase.
install_packages() {
  install_pacman_packages "${PROFILE_PACMAN[@]}"
}

main() {
  if ! command -v omarchy >/dev/null 2>&1; then
    log_error "install-omarchy.sh must be run on Omarchy"
    return 1
  fi

  installer_main omarchy "$@"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
