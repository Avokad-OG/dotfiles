#!/usr/bin/env bash
# Ubuntu/Debian installer for a virtual machine: the same editor and tooling as
# the regular profile, user-local, without the .NET SDK.
#
# Everything installed is declared in manifest.sh; this file parses the flags and
# runs the profile. Writes nothing to /etc and asks for sudo only when an apt
# package is actually missing.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-vm-ubuntu.sh [--no-bootstrap] [--check]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

usage() { log_info "usage: ${0##*/} [--no-bootstrap] [--check]"; }

main() {
  local check=0

  while (($# > 0)); do
    case "$1" in
    --check) check=1 ;;
    --no-bootstrap) SKIP_BOOTSTRAP=1 ;;
    -h | --help)
      usage
      return 0
      ;;
    *)
      log_error "unknown option: $1"
      usage
      return 1
      ;;
    esac
    shift
  done

  if ! CPU_ARCHITECTURE="$(cpu_architecture)"; then
    return 1
  fi

  if ((check)); then
    apply_profile vm check
    return 0
  fi

  apply_profile vm
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
