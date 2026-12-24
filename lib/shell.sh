# shellcheck shell=bash
# The shell this library requires, the platform it runs on, and the architecture the
# runner cannot detect for itself.

# --- bash version ---------------------------------------------------------------
# macOS ships bash 3.2 at /usr/bin/bash. This machinery needs 4 or newer:
# associative arrays for de-duplication, mapfile for the block lists, and case
# conversion in the profile lookups. Re-exec under a newer bash rather than
# degrading the code to the oldest shell Apple still ships.
require_bash4() {
  local candidate major

  if ((BASH_VERSINFO[0] >= 4)); then
    return 0
  fi

  # A second pass that is still too old means the replacement bash was not what we
  # thought; fail loudly rather than re-exec forever.
  if [[ -n "${DOTFILES_REEXEC:-}" ]]; then
    log_error "already re-executed once and bash is still ${BASH_VERSINFO[0]}.x; stopping"
    log_info "check what a newer bash reports: /opt/homebrew/bin/bash --version"
    return 1
  fi

  # Homebrew's bash, in either prefix. It is not keg-only, so it lands in bin/.
  for candidate in /opt/homebrew/bin/bash /usr/local/bin/bash; do
    [[ -x "$candidate" ]] || continue
    major="$("$candidate" -c 'printf %s "$BASH_VERSINFO"' 2>/dev/null)" || continue
    [[ "${major:-0}" -ge 4 ]] 2>/dev/null || continue
    log_info "re-running under $candidate (bash $major)"
    # shellcheck disable=SC2093 # exec is the point: the rest must not run under 3.2
    DOTFILES_REEXEC=1 exec "$candidate" "$0" "$@"
  done

  if ! is_macos; then
    log_error "this installer needs bash 4 or newer; found $BASH_VERSION"
    log_info "install bash, then re-run"
    return 1
  fi

  # Homebrew's own installer runs under 3.2, so bash 4 can be fetched from there
  # before any of the block machinery runs.
  log_info "macOS ships bash 3.2; installing a current bash through Homebrew first"
  install_homebrew || return 1

  if ! candidate="$(brew_path)"; then
    log_error "brew was not found after installing Homebrew"
    return 1
  fi

  "$candidate" install bash || {
    log_error "could not install bash through Homebrew"
    return 1
  }

  candidate="$(dirname "$(dirname "$candidate")")/bin/bash"
  if [[ ! -x "$candidate" ]]; then
    log_error "bash was installed, but not at $candidate"
    return 1
  fi

  log_info "re-running under $candidate"
  DOTFILES_REEXEC=1 exec "$candidate" "$0" "$@"
}

# Whether manifest.sh declares PROFILE_<NAME>. Written without ${var^^} so that the
# check itself runs under the bash macOS ships, before the re-exec above.
profile_declared() {
  local name

  name="PROFILE_$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')"
  declare -p "$name" >/dev/null 2>&1
}

# --- platform -----------------------------------------------------------------
# Three package managers, one block list: a block declares its apt, brew and pacman
# name side by side, and the platform decides which one is installed.
is_macos() {
  [[ "$(uname -s)" == "Darwin" ]]
}

# Whether this is the Debian family: Ubuntu, Debian and Raspberry Pi OS. ID and
# ID_LIKE decide it; macOS and Omarchy take precedence so a machine carrying
# both markers is not also Debian.
is_debian() {
  local os_release="${DOTFILES_OS_RELEASE:-/etc/os-release}"

  if is_macos || is_omarchy; then
    return 1
  fi
  [[ -r "$os_release" ]] && grep -qE '^(ID|ID_LIKE)=.*(ubuntu|debian|raspbian)' "$os_release"
}

# Whether this is an Omarchy machine. Arch Linux ARM reports ID=archarm (and a
# machine set up from Arch's own aarch64 reports ID=arch), so the omarchy
# command is the marker that works on every image; ID=omarchy still matches the
# x86 images that set it.
is_omarchy() {
  if command -v omarchy >/dev/null 2>&1; then
    return 0
  fi
  local os_release="${DOTFILES_OS_RELEASE:-/etc/os-release}"
  [[ -r "$os_release" ]] && grep -qx 'ID=omarchy' "$os_release"
}

# The package manager this platform installs through.
package_manager() {
  if is_macos; then
    printf 'brew\n'
  elif is_omarchy; then
    printf 'pacman\n'
  else
    printf 'apt\n'
  fi
}

# The shell rc file the blocks write to: macOS runs zsh, the Debian family and
# Omarchy bash. Blocks default their rc step to this, so one snippet serves both.
rc_default() {
  if is_macos; then
    printf '%s\n' "$HOME/.zshrc"
  else
    printf '%s\n' "$HOME/.bashrc"
  fi
}

# Return CPU architecture in the naming convention used by Neovim releases.
cpu_architecture() {
  local raw_arch
  raw_arch="$(uname -m)" || return 1

  case "$raw_arch" in
  x86_64 | amd64)
    printf '%s\n' "x86_64"
    ;;
  arm64 | aarch64)
    printf '%s\n' "arm64"
    ;;
  *)
    log_error "unsupported architecture: $raw_arch"
    return 1
    ;;
  esac
}

run_quietly() {
  if ! "$@" >/dev/null 2>&1; then
    log_error "command failed: $*"
    return 1
  fi
}
