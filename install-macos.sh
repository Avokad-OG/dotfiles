#!/usr/bin/env bash
# macOS installer: Xcode Command Line Tools and Homebrew, then a profile.
#
# Everything installed is declared in manifest.sh; this file parses the flags,
# prepares the two things Homebrew cannot install for itself, and runs one
# profile. Those two are a prelude rather than blocks because the package phase
# needs brew to exist before any block can name a formula.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-macos.sh [--profile macos] [--no-bootstrap] [--check]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

usage() {
  log_info "usage: ${0##*/} [--profile <name>] [--no-bootstrap] [--check]"
  log_info "profiles: ${PROFILE_NAMES[*]} (default: macos)"
}

profile_declared() {
  declare -p "PROFILE_${1^^}" >/dev/null 2>&1
}

# Interrupting the download leaves Apple's installer dialog open, so say what
# happened rather than exiting silently.
xcode_install_interrupted() {
  log_error "user cancelled Xcode Command Line Tools installation"
  exit 130
}

install_xcode() {
  # Homebrew requires Xcode Command Line Tools; full Xcode is not required.
  local label
  local waited

  if /usr/bin/xcode-select -p >/dev/null 2>&1; then
    log_ok "Xcode Command Line Tools already installed"
    return 0
  fi

  # Preferred on older macOS: Apple offers CLT through Software Update, either
  # as a fresh install or an upgrade. Current macOS versions only list CLT there
  # when one is already installed but outdated, so this usually finds nothing on
  # a fresh machine and we fall through to xcode-select below.
  label="$(/usr/sbin/softwareupdate --list 2>/dev/null |
    sed -n 's/^[[:space:]]*\* Label: \(Command Line Tools for Xcode.*\)$/\1/p' |
    head -n 1)"

  trap xcode_install_interrupted INT TERM
  if [[ -n "$label" ]]; then
    log_info "installing Xcode Command Line Tools: $label"
    if ! /usr/sbin/softwareupdate --install --agree-to-license "$label"; then
      trap - INT TERM
      log_error "Xcode Command Line Tools installation failed"
      return 1
    fi
  else
    # Fresh installs are not offered through Software Update: Apple gates them
    # behind an "install on demand" marker that only xcode-select --install
    # creates. That command shows Apple's installer dialog and downloads in the
    # background, so request it and poll until the tools are in place. If an
    # installation is already in progress, requesting again fails; ignore that
    # and keep waiting.
    log_info "requesting the Xcode Command Line Tools installation"
    /usr/bin/xcode-select --install 2>/dev/null || true

    waited=0
    until /usr/bin/xcode-select -p >/dev/null 2>&1; do
      if ((waited >= 600)); then # 10 minutes
        trap - INT TERM
        log_error "timed out waiting for the Xcode Command Line Tools installation"
        log_info "click Install in the dialog if it is still open, or re-run this installer"
        return 1
      fi
      sleep 5
      waited=$((waited + 5))
    done
  fi
  trap - INT TERM

  if ! /usr/bin/xcode-select -p >/dev/null 2>&1; then
    log_error "Xcode Command Line Tools installation completed, but they were not found"
    return 1
  fi

  log_ok "Xcode Command Line Tools installed"
}

main() {
  local check=0 profile=macos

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

  if [[ "$(uname -s)" != "Darwin" ]]; then
    log_error "install-macos.sh must be run on macOS"
    return 1
  fi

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

  install_xcode || return 1
  install_homebrew || return 1
  apply_profile "$profile"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
