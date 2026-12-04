#!/usr/bin/env bash
# macOS installer: Xcode Command Line Tools and Homebrew, then a profile.
#
# Everything installed is declared in manifest.sh. Flag parsing, profile validation
# and the phases live in lib.sh; this file names the default profile and defines the
# prelude — the two things Homebrew cannot install for itself, which come before the
# profile because the package phase needs brew to exist before a block names a
# formula.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-macos.sh [--profile macos] [--no-bootstrap] [--check]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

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

# Homebrew itself, which the package phase needs before it can run, so the prelude
# calls this rather than a profile step. No `brew upgrade`: the profile lists what this
# repo installs, and upgrading the rest of the machine is not a dotfile's job.
install_homebrew() {
  local brew installer

  if brew="$(brew_path)"; then
    log_ok "Homebrew already installed ($brew)"
    brew_export_path || true
    return 0
  fi

  log_info "installing Homebrew"
  installer="$(curl -fsSL "$HOMEBREW_INSTALLER_URL")" || {
    log_error "could not download $HOMEBREW_INSTALLER_URL"
    return 1
  }
  /bin/bash -c "$installer" || {
    log_error "the Homebrew installer failed"
    return 1
  }

  if ! brew="$(brew_path)"; then
    log_error "Homebrew installation completed, but brew was not found"
    return 1
  fi

  brew_export_path || true
  log_ok "Homebrew installed ($brew)"
}

# Homebrew packages for the profile, through a Brewfile generated from the resolved
# lists. `brew bundle` is idempotent, so a repeat run reports them already present,
# and only what the profile names is installed — never a system-wide upgrade.
install_brew_packages() {
  local brew pkg brewfile

  if ((${#PROFILE_BREW[@]} + ${#PROFILE_CASKS[@]} == 0)); then
    log_skip "this profile names no Homebrew packages"
    return 0
  fi

  if ! brew="$(brew_path)"; then
    log_error "brew was not found; cannot install ${#PROFILE_BREW[@]} formulae"
    return 1
  fi

  # Generated, not tracked: a committed Brewfile is a second source of truth that
  # drifts from the blocks the moment one of them changes.
  brewfile="$(mktemp)"
  {
    printf '# generated from the %s profile; edit the blocks instead\n' "$PROFILE"
    for pkg in "${PROFILE_BREW[@]}"; do
      printf 'brew "%s"\n' "$pkg"
    done
    for pkg in "${PROFILE_CASKS[@]}"; do
      printf 'cask "%s"\n' "$pkg"
    done
  } >"$brewfile"

  log_info "installing Homebrew formulae: ${PROFILE_BREW[*]}"
  if ((${#PROFILE_CASKS[@]})); then
    log_info "installing casks: ${PROFILE_CASKS[*]}"
  fi

  if ! "$brew" bundle --file="$brewfile"; then
    rm -f "$brewfile"
    log_error "brew bundle failed; the generated Brewfile was $brewfile"
    return 1
  fi

  rm -f "$brewfile"
  log_ok "Homebrew packages installed"
}

# The hook apply_profile calls for its package phase: the prefix first, because the
# steps below shell out to brew-installed tools, then one bundle run.
install_packages() {
  brew_export_path || true
  install_brew_packages
}

# Runs before the profile, and only when the run is real (a --check resolves the
# profile and stops without needing either of these).
installer_prelude() {
  install_xcode || return 1
  install_homebrew || return 1
}

main() {
  if [[ "$(uname -s)" != "Darwin" ]]; then
    log_error "install-macos.sh must be run on macOS"
    return 1
  fi

  installer_main macos "$@"
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
