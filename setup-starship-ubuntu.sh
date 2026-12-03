#!/usr/bin/env bash
# Enable Starship as the bash prompt on Debian/Ubuntu.
#
# The work lives in features/starship.sh; this wrapper stays so the script can
# still be run on its own, which is how the installers invoke it.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

starship_install
append_rc_block "shell/starship.bash" "$HOME/.bashrc"
