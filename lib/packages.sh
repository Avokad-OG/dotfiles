# shellcheck shell=bash
# What any package phase needs from the library: elevation, and where Homebrew lives.
# The packages themselves are installed by each installer, through install_packages.
# shellcheck disable=SC2034  # SUDO is read by link() here and by the installers

prepare_sudo() {
  SUDO=()

  if [[ $EUID -eq 0 ]]; then
    return 0
  fi

  if ! command -v sudo >/dev/null 2>&1; then
    log_error "sudo is not installed"
    return 1
  fi

  # Probe with a command, not `sudo -v`: NOPASSWD applies to commands, while -v
  # refreshes credentials and demands a password even under NOPASSWD. `-n` keeps
  # the probe from hanging when there is no terminal, and when it succeeds the
  # later calls stay non-interactive so a failure to escalate is reported instead
  # of waiting on a prompt nobody will answer.
  if sudo -n true 2>/dev/null; then
    log_ok "administrator access confirmed without a password"
    SUDO=(sudo -n)
    return 0
  fi

  log_info "requesting administrator access"
  if ! sudo -v; then
    log_error "sudo authentication failed"
    return 1
  fi

  SUDO=(sudo)
}

# Homebrew's location differs between Apple Silicon and Intel, and `brew` is not
# necessarily on PATH in a non-login shell.
brew_path() {
  local candidate

  if command -v brew >/dev/null 2>&1; then
    command -v brew
    return 0
  fi

  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

# Homebrew's binaries are not on PATH until a login shell sources `brew shellenv`,
# and this process usually started before Homebrew existed: brew_path still finds it
# through its absolute fallback, so `brew bundle` works while `command -v gh` and
# `command -v nvim` find nothing. Put the prefix on PATH for everything that follows.
brew_export_path() {
  local brew prefix dir

  brew="$(brew_path)" || return 1

  if ! prefix="$("$brew" --prefix 2>/dev/null)"; then
    prefix="$(dirname "$(dirname "$brew")")"
  fi

  [[ -d "$prefix/bin" ]] && PATH="$prefix/bin:$PATH"

  # python@3.x is keg-only, so its interpreter is only reachable through libexec.
  for dir in "$prefix"/opt/python@3.*/libexec/bin; do
    [[ -d "$dir" ]] && PATH="$dir:$PATH"
  done

  export PATH
}
