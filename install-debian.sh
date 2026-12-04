#!/usr/bin/env bash
# Debian-family (apt-based) installer — Ubuntu, Debian and Raspberry Pi OS: the
# user tools and dotfiles this repository provides. One script for the family;
# which blocks it installs is the profile, not the filename.
#
# Everything installed is declared in manifest.sh; this file parses the flags and
# runs one profile. No keyd/hypr or other /etc changes are performed, and sudo is
# requested only when an apt package is actually missing.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-debian.sh [--profile regular|vm|pi] [--no-bootstrap] [--check]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

usage() {
  log_info "usage: ${0##*/} [--profile <name>] [--no-bootstrap] [--check]"
  log_info "profiles: ${PROFILE_NAMES[*]} (default: regular)"
}

# A profile is declared in manifest.sh as PROFILE_<NAME>, so adding one needs no
# change here.
profile_declared() {
  declare -p "PROFILE_${1^^}" >/dev/null 2>&1
}

main() {
  local check=0 profile=regular

  while (($# > 0)); do
    case "$1" in
    --profile)
      if (($# < 2)); then
        log_error "--profile needs a value"
        usage
        return 1
      fi
      profile="$2"
      shift
      ;;
    --profile=*) profile="${1#*=}" ;;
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

  if ! profile_declared "$profile"; then
    log_error "unknown profile: $profile (known: ${PROFILE_NAMES[*]})"
    return 1
  fi

  if ! CPU_ARCHITECTURE="$(cpu_architecture)"; then
    return 1
  fi

  if ((check)); then
    apply_profile "$profile" check
    return 0
  fi

  apply_profile "$profile"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
