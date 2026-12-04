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

main() {
  installer_main regular "$@"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
