#!/usr/bin/env bash
# Debian-family (apt-based) installer — Ubuntu, Debian and Raspberry Pi OS: the
# user tools and dotfiles this repository provides. One script for the family;
# which blocks it installs is the profile, not the filename.
#
# Everything installed is declared in manifest.sh. Flag parsing, profile validation
# and the phases live in lib.sh; this file names the default profile. No keyd/hypr
# or other /etc changes are performed, and sudo is requested only when an apt
# package is actually missing.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-debian.sh [--profile regular|vm|pi] [--no-bootstrap] [--check]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

# The platform's package phase: apt, called once with every package the profile names.
# Apt is idempotent, but to avoid re-running update/install on a repeat run, only the
# missing packages are attempted and nothing is upgraded.
install_apt_packages() {
  local pkg
  local -a to_install=()

  for pkg in "$@"; do
    if dpkg-query -W -f='${db:Status-Abbrev}' "$pkg" 2>/dev/null | grep -q '^ii'; then
      log_ok "$pkg already installed"
    else
      to_install+=("$pkg")
    fi
  done

  if ((${#to_install[@]} == 0)); then
    log_skip "all apt packages already installed; nothing to do"
    return 0
  fi

  ((${#SUDO[@]})) || prepare_sudo
  log_info "installing apt packages: ${to_install[*]}"
  run_quietly "${SUDO[@]}" apt-get update
  run_quietly "${SUDO[@]}" apt-get install -y "${to_install[@]}"
}

# The hook apply_profile calls for its package phase.
install_packages() {
  install_apt_packages "${PROFILE_APT[@]}"
}

main() {
  installer_main regular "$@"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
