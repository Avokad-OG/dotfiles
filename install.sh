#!/usr/bin/env bash
# Per-OS dotfiles installer dispatcher.
#
# Detects the distro and runs the matching installer:
#   install-omarchy.sh  Arch / Omarchy: keyd + nvim + tmux configs
#   install-debian.sh   Debian family — Ubuntu, Debian, Raspberry Pi OS: one
#                       script, and the profile decides what it installs
#   install-macos.sh    macOS: Xcode Command Line Tools + Homebrew
#
# Usage: ./install.sh [--profile regular|vm|pi] [other flags pass through]
#
# On the Debian family this asks which profile to install when a terminal is
# attached; --profile answers it and keeps the run unattended.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# The accepted profile names are declared next to the profiles themselves, so the
# prompt cannot drift from what the installer accepts.
# shellcheck source=manifest.sh
source "$SCRIPT_DIR/manifest.sh"

# Detect the operating system. Returns one of:
#   arch | macos | debian | pi | unknown
detect_os() {
  if [[ "$(uname -s)" == "Darwin" ]]; then
    echo "macos"
    return 0
  fi

  local os_id
  local os_codename
  # shellcheck disable=SC1091
  . /etc/os-release
  os_id="${ID:-}"
  os_codename="${VERSION_CODENAME:-}"

  if [[ "$(uname -m)" == "aarch64" ]] &&
    [[ "$os_codename" == "trixie" ]] &&
    [[ "$os_id" == "debian" || "$os_id" == "raspbian" ]]; then
    echo "pi"
    return 0
  fi

  case "${os_id} ${ID_LIKE:-}" in
  *arch*) echo "arch" ;;
  *ubuntu* | *debian* | *raspbian*) echo "debian" ;;
  *) echo "unknown" ;;
  esac
}

describe_profile() {
  case "$1" in
  regular) printf 'editor, shell tools, git/tmux extras and the .NET SDK' ;;
  vm) printf 'the editor and shell tools only, no .NET SDK' ;;
  pi) printf 'the same as vm plus git/tmux extras, no .NET SDK' ;;
  *) printf 'a block selection from manifest.sh' ;;
  esac
}

# Which profile to install. Detecting the OS is reliable; how much to install is a
# preference, so that is the one thing worth asking. A piped or unattended run gets
# the default instead of blocking on a read.
choose_profile() {
  local default="$1"
  local name choice raw i

  if [[ ! -t 0 ]]; then
    printf '%s\n' "$default"
    return 0
  fi

  printf '\nWhich setup for this machine?\n' >&2
  i=1
  for name in "${PROFILE_NAMES[@]}"; do
    if [[ "$name" == "$default" ]]; then
      printf '  %d) %-8s %s (default)\n' "$i" "$name" "$(describe_profile "$name")" >&2
    else
      printf '  %d) %-8s %s\n' "$i" "$name" "$(describe_profile "$name")" >&2
    fi
    i=$((i + 1))
  done
  printf 'Choice [%s]: ' "$default" >&2

  read -r choice || choice=""
  choice="${choice:-$default}"
  raw="$choice"

  # A number picks by position; anything else must be a profile name.
  if [[ "$choice" =~ ^[0-9]+$ ]]; then
    choice="${PROFILE_NAMES[$((choice - 1))]:-}"
  fi

  if [[ -z "$choice" || " ${PROFILE_NAMES[*]} " != *" $choice "* ]]; then
    printf 'Error: unknown choice: %s\n' "$raw" >&2
    return 1
  fi

  printf '%s\n' "$choice"
}

# One entry point for the whole Debian family; only the default profile differs.
run_debian_family() {
  local default="$1"
  shift
  local -a args=("$@")
  local arg profile

  for arg in "$@"; do
    if [[ "$arg" == --profile || "$arg" == --profile=* ]]; then
      exec "$SCRIPT_DIR/install-debian.sh" "${args[@]}"
    fi
  done

  profile="$(choose_profile "$default")" || exit 1
  exec "$SCRIPT_DIR/install-debian.sh" "${args[@]}" --profile "$profile"
}

main() {
  local os
  os="$(detect_os)"
  echo "Detected OS: $os"

  case "$os" in
  arch) exec "$SCRIPT_DIR/install-omarchy.sh" "$@" ;;
  macos) exec "$SCRIPT_DIR/install-macos.sh" "$@" ;;
  pi) run_debian_family pi "$@" ;;
  debian) run_debian_family regular "$@" ;;
  *)
    echo "Error: unsupported OS ($(. /etc/os-release; echo "${ID:-unknown}"))" >&2
    echo "Supported: macOS, Arch/Omarchy, and the Debian family (Ubuntu, Debian, Raspberry Pi OS)" >&2
    exit 1
    ;;
  esac
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
