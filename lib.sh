#!/usr/bin/env bash
# Shared helpers for all per-OS installer scripts.
#
# The caller must set DOTFILES_DIR before sourcing this file. Debian-based
# helpers additionally expect CPU_ARCHITECTURE to be set to x86_64 or arm64.
# Never overwrites existing paths; safe to re-run.

SUDO=()
DOTNET_DIR="${DOTNET_DIR:-$HOME/.dotnet}"
# 10.0.404 is the first patch whose runtime (10.0.15) supports OpenSSL 4, which
# Ubuntu 26.10 ships. Earlier SDKs abort every HTTPS call on such a host with
# "No usable version of libssl was found".
DOTNET_VERSION="${DOTNET_VERSION:-10.0.404}"
LUA_VERSION="${LUA_VERSION:-5.4}"
LUA_ROCKS_BIN="${LUA_ROCKS_BIN:-$HOME/.luarocks/bin}"
# "latest" follows the upstream release; set a version (0.12.5) to pin one. The
# install step compares what is on disk with the tag and only downloads when they
# differ, so "latest" also updates an existing install.
NEOVIM_VERSION="${NEOVIM_VERSION:-latest}"
NEOVIM_INSTALL_ROOT="${NEOVIM_INSTALL_ROOT:-$HOME/.local/opt}"
SQLS_VERSION="${SQLS_VERSION:-0.2.48}"
CSHARPIER_VERSION="${CSHARPIER_VERSION:-1.2.6}"
NERD_FONT_URL="${NERD_FONT_URL:-https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.tar.xz}"
DOTNET_INSTALLER_URL="${DOTNET_INSTALLER_URL:-https://dot.net/v1/dotnet-install.sh}"
HOMEBREW_INSTALLER_URL="${HOMEBREW_INSTALLER_URL:-https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh}"
TPM_REPOSITORY="${TPM_REPOSITORY:-https://github.com/tmux-plugins/tpm}"
# Milliseconds the headless editor session may wait for parsers and tools.
# The bootstrap wait stops for either reason: a hard cap on the whole step, and a
# shorter window with no progress at all, so a download that will never finish is
# reported in minutes rather than burning the cap.
BOOTSTRAP_TIMEOUT_MS="${BOOTSTRAP_TIMEOUT_MS:-600000}"
BOOTSTRAP_STALL_MS="${BOOTSTRAP_STALL_MS:-180000}"
# Set by an installer's --no-bootstrap: the first interactive launch then does
# the plugin, parser and tool installation itself.
SKIP_BOOTSTRAP="${SKIP_BOOTSTRAP:-0}"

# --- logging ------------------------------------------------------------------
# Every message goes through these, so a run reads as a list of levels and a
# problem is visible without reading the sentence. Colour is dropped when stdout
# is not a terminal or NO_COLOR is set, so redirected logs stay plain text.
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  LOG_RESET=$'\033[0m'
  LOG_C_INFO=$'\033[36m'
  LOG_C_OK=$'\033[32m'
  LOG_C_SKIP=$'\033[90m'
  LOG_C_WARN=$'\033[33m'
  LOG_C_ERROR=$'\033[1;31m'
else
  LOG_RESET=""
  LOG_C_INFO=""
  LOG_C_OK=""
  LOG_C_SKIP=""
  LOG_C_WARN=""
  LOG_C_ERROR=""
fi

# _log <LEVEL> <colour> <stream> <message...>
_log() {
  local level="$1" colour="$2" stream="$3"
  shift 3
  printf '%s[%s]%s %s\n' "$colour" "$level" "$LOG_RESET" "$*" >&"$stream"
}

log_info() { _log INFO "$LOG_C_INFO" 1 "$@"; }
log_ok() { _log OK "$LOG_C_OK" 1 "$@"; }
log_skip() { _log SKIP "$LOG_C_SKIP" 1 "$@"; }
log_warn() { _log WARN "$LOG_C_WARN" 2 "$@"; }
log_error() { _log ERROR "$LOG_C_ERROR" 2 "$@"; }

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
# Two package managers, one block list: a block declares its apt name and its brew
# name side by side, and the platform decides which one is installed.
is_macos() {
  [[ "$(uname -s)" == "Darwin" ]]
}

# The shell rc file the blocks write to: macOS runs zsh, the Debian family bash.
# Blocks default their rc step to this, so one snippet serves both.
rc_default() {
  if is_macos; then
    printf '%s\n' "$HOME/.zshrc"
  else
    printf '%s\n' "$HOME/.bashrc"
  fi
}

# Link $src into $dst if $dst is absent. Never overwrites existing paths:
#   - $dst already a symlink to $src            -> ok
#   - $dst a symlink to something else          -> skip (reported)
#   - $dst exists as a real file/dir            -> skip (reported)
link() {
  local src="$1"
  local dst="$2"

  if [[ ! -e "$src" ]]; then
  log_error "link source does not exist: $src"
    return 1
  fi

  if [[ -L "$dst" ]]; then
    local target
    target="$(readlink "$dst")"
    if [[ "$target" == "$src" ]]; then
      log_ok "$dst already linked"
    else
      log_skip "$dst symlinks to $target (not the repo)"
    fi
    return 0
  fi

  if [[ -e "$dst" ]]; then
    log_skip "$dst exists and is not a symlink; repo config not applied"
    return 0
  fi

  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  log_ok "linked: $dst -> $src"
}

# Link a root-owned path using the caller's prepared sudo command.
link_system() {
  local src="$1"
  local dst="$2"
  local target

  if [[ ! -e "$src" ]]; then
    log_error "link source does not exist: $src"
    return 1
  fi

  if "${SUDO[@]}" test -L "$dst"; then
    target="$("${SUDO[@]}" readlink "$dst")"
    if [[ "$target" == "$src" ]]; then
      log_ok "$dst already linked"
    else
      log_skip "$dst symlinks to $target (not the repo)"
    fi
    return 0
  fi

  if "${SUDO[@]}" test -e "$dst"; then
    log_skip "$dst exists and is not a symlink; repo config not applied"
    return 0
  fi

  "${SUDO[@]}" mkdir -p "$(dirname "$dst")"
  "${SUDO[@]}" ln -s "$src" "$dst"
  log_ok "linked: $dst -> $src (via sudo)"
}

# Prepare the optional sudo command used by Linux installers. macOS does not
# call this function because its installers handle privileges independently.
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

# Debian/Ubuntu helpers. Apt itself is idempotent, but to avoid re-running
# apt-get update/install on repeat runs, only attempt the packages that are
# actually missing and skip upgrades when none are pending.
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

# Homebrew itself, which the package phase needs before it can run, so this is a
# prelude call rather than a step. No `brew upgrade`: the profile lists what this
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
    printf '# generated from the %s profile by lib.sh; edit the blocks instead\n' "$PROFILE"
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

# The managed Neovim's path and presence are decided by features/neovim.sh, so
# a copy that merely sits on PATH cannot shadow the pinned install.



# The Neovim release download lives in features/neovim.sh with the block that
# owns it.





# npm, luacheck and the .NET SDK are installed by the feature blocks that own
# them: features/neovim.sh and features/neovim-dotnet.sh.


run_quietly() {
  if ! "$@" >/dev/null 2>&1; then
    log_error "command failed: $*"
    return 1
  fi
}

# --- Feature blocks -----------------------------------------------------------
# A profile is an ordered list of blocks declared in manifest.sh; each block is a
# file under features/ that declares what it contributes. This section resolves
# those declarations and runs them in fixed phases.
#
# Block names may contain hyphens; the arrays inside a block use underscores:
# block "neovim-node" -> feature_neovim_node_apt.

FEATURE_KEYS=(apt brew cask mason parsers links requires steps)

if [[ -f "$DOTFILES_DIR/manifest.sh" ]]; then
  # shellcheck source=manifest.sh
  source "$DOTFILES_DIR/manifest.sh"
fi

feature_path() {
  printf '%s/features/%s.sh\n' "$DOTFILES_DIR" "$1"
}

# feature_var <block> <key> -> feature_<block_with_underscores>_<key>
feature_var() {
  printf 'feature_%s_%s\n' "${1//-/_}" "$2"
}

# Print one contribution list, one entry per line. A missing array is empty.
feature_entries() {
  local var values

  var="$(feature_var "$1" "$2")"
  declare -p "$var" >/dev/null 2>&1 || return 0

  eval "values=(\"\${${var}[@]}\")"
  ((${#values[@]} == 0)) || printf '%s\n' "${values[@]}"
}

feature_contributes() {
  local key
  for key in "${FEATURE_KEYS[@]}"; do
    [[ -n "$(feature_entries "$1" "$key")" ]] && return 0
  done
  return 1
}

# Every array name a block file could legitimately declare. Needed as one set:
# "neovim" is a prefix of "neovim-dotnet", so a per-block prefix test would
# report the neighbour's arrays as unknown.
feature_allowed_names() {
  local file block key

  for file in "$DOTFILES_DIR"/features/*.sh; do
    [[ -f "$file" ]] || continue
    block="$(basename "$file" .sh)"
    for key in "${FEATURE_KEYS[@]}"; do
      feature_var "$block" "$key"
      echo
    done
  done
}

profile_blocks() {
  local var="PROFILE_${1^^}" blocks

  if ! declare -p "$var" >/dev/null 2>&1; then
    log_error "unknown profile: $1"
    return 1
  fi

  eval "blocks=(\"\${${var}[@]}\")"
  ((${#blocks[@]} == 0)) || printf '%s\n' "${blocks[@]}"
}

# Check a profile without installing anything. Every rule that can be broken by
# editing the manifest or a block is caught here, before the first install.
manifest_validate() {
  local profile="$1"
  local -a blocks=() errors=()
  local -A enabled=()
  local block file name entry source order=0

  mapfile -t blocks < <(profile_blocks "$profile") || return 1

  if ((${#blocks[@]} == 0)); then
    log_error "profile $profile lists no blocks"
    return 1
  fi

  # A feature_* variable that no block file accounts for is a typo or a leftover.
  local allowed
  allowed="$(feature_allowed_names)"
  for name in $(compgen -A variable | grep -F 'feature_' || true); do
    grep -qxF -- "$name" <<<"$allowed" ||
      errors+=("unknown feature array (no block declares it): $name")
  done

  # Blocks were sourced once, with lib.sh. A failure there is reported here, with the
  # rest of this run's problems, so one pass lists everything wrong with the repo.
  if ((${#LOADED_BLOCK_ERRORS[@]})); then
    errors+=("${LOADED_BLOCK_ERRORS[@]}")
    LOADED_BLOCK_ERRORS=()
  fi

  for block in "${blocks[@]}"; do
    file="$(feature_path "$block")"

    if [[ ! -f "$file" ]]; then
      errors+=("block '$block' has no file: features/$block.sh")
      continue
    fi

    feature_contributes "$block" ||
      errors+=("features/$block.sh declares no contribution")

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      declare -F "$entry" >/dev/null ||
        errors+=("features/$block.sh: step is not a function: $entry")
    done < <(feature_entries "$block" steps)

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      if [[ "$entry" != *"|"* ]]; then
        errors+=("features/$block.sh: link has no '|': $entry")
        continue
      fi
      source="${entry%%|*}"
      [[ -e "$DOTFILES_DIR/$source" ]] ||
        errors+=("features/$block.sh: link source missing: $source")
    done < <(feature_entries "$block" links)

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      [[ -n "${enabled[$entry]:-}" ]] ||
        errors+=("features/$block.sh requires '$entry', which is not enabled before it")
    done < <(feature_entries "$block" requires)

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      [[ "$entry" != *=* ]] && continue
      [[ -n "${entry%%=*}" && -n "${entry##*=}" ]] ||
        errors+=("features/$block.sh: malformed mason entry: $entry")
    done < <(feature_entries "$block" mason)

    enabled[$block]=$order
    order=$((order + 1))
  done

  # The editor block is mandatory: a profile without it is not a usable install.
  if [[ -z "${enabled[neovim]:-}" ]]; then
    errors+=("profile $profile has no 'neovim' block")
  fi

  if ((${#errors[@]})); then
    for entry in "${errors[@]}"; do
      log_error "$entry"
    done
    return 1
  fi

  return 0
}

# Turn a validated profile into the lists the phases consume.
# Print every entry the profile's blocks declare under $key, one per line, in
# profile order and without repeats: the first block to declare a name keeps it.
# The five lists that are only names — brew, cask, parsers, links, steps — are
# collected here; apt and mason carry rules of their own and stay explicit below.
profile_key_entries() {
  local key="$1"
  local block entry
  local -A seen=()

  for block in "${PROFILE_BLOCKS[@]}"; do
    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      [[ -n "${seen[$entry]:-}" ]] && continue
      seen[$entry]=1
      printf '%s\n' "$entry"
    done < <(feature_entries "$block" "$key")
  done
}

resolve_profile() {
  local profile="$1"
  local -a blocks=()
  local -A apt_owner=() mason_bin=() seen_apt=() seen_mason=()
  local block entry tool bin

  PROFILE="$profile"
  mapfile -t blocks < <(profile_blocks "$profile") || return 1

  PROFILE_BLOCKS=("${blocks[@]}")
  PROFILE_APT=()
  PROFILE_BREW=()
  PROFILE_CASKS=()
  PROFILE_MASON=()
  PROFILE_MASON_BINS=()
  PROFILE_PARSERS=()
  PROFILE_LINKS=()
  PROFILE_STEPS=()

  for block in "${blocks[@]}"; do
    # The first block to claim a package owns it; a second claimant is worth a
    # warning because the install still works, the declaration is just ambiguous.
    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      if [[ -n "${apt_owner[$entry]:-}" && "${apt_owner[$entry]}" != "$block" ]]; then
        log_warn "$entry is claimed by both ${apt_owner[$entry]} and $block"
      fi
      apt_owner[$entry]="$block"
      [[ -n "${seen_apt[$entry]:-}" ]] && continue
      seen_apt[$entry]=1
      PROFILE_APT+=("$entry")
    done < <(feature_entries "$block" apt)

    # A tool's binary is not always named after the tool, and one tool declared
    # with two binaries is a bug in the blocks rather than something to resolve.
    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      tool="${entry%%=*}"
      bin="$tool"
      [[ "$entry" == *=* ]] && bin="${entry#*=}"

      if [[ -n "${mason_bin[$tool]:-}" && "${mason_bin[$tool]}" != "$bin" ]]; then
        log_error "mason tool $tool declared with two binaries: ${mason_bin[$tool]} and $bin"
        return 1
      fi
      mason_bin[$tool]="$bin"

      [[ -n "${seen_mason[$tool]:-}" ]] && continue
      seen_mason[$tool]=1
      PROFILE_MASON+=("$tool")
      PROFILE_MASON_BINS+=("$bin")
    done < <(feature_entries "$block" mason)
  done

  mapfile -t PROFILE_BREW < <(profile_key_entries brew)
  mapfile -t PROFILE_CASKS < <(profile_key_entries cask)
  mapfile -t PROFILE_PARSERS < <(profile_key_entries parsers)
  mapfile -t PROFILE_LINKS < <(profile_key_entries links)
  mapfile -t PROFILE_STEPS < <(profile_key_entries steps)

  return 0
}

profile_report() {
  local block apt brew cask

  echo "profile: $PROFILE"
  printf '  manager: %s\n' "$(is_macos && echo brew || echo apt)"
  printf '  blocks:  %s\n' "${PROFILE_BLOCKS[*]}"

  for block in "${PROFILE_BLOCKS[@]}"; do
    apt="$(feature_entries "$block" apt | grep -c . || true)"
    brew="$(feature_entries "$block" brew | grep -c . || true)"
    cask="$(feature_entries "$block" cask | grep -c . || true)"
    printf '  %-16s apt %-2s brew %-2s cask %-2s mason %-2s parsers %-2s links %-2s steps %-2s\n' \
      "$block" "$apt" "$brew" "$cask" \
      "$(feature_entries "$block" mason | grep -c . || true)" \
      "$(feature_entries "$block" parsers | grep -c . || true)" \
      "$(feature_entries "$block" links | grep -c . || true)" \
      "$(feature_entries "$block" steps | grep -c . || true)"
  done

  # Inactive lists are printed as empty so the report shows which package manager
  # this profile uses instead of leaving the reader to infer it.
  printf '  apt:     %s\n' "${PROFILE_APT[*]:-}"
  printf '  brew:    %s\n' "${PROFILE_BREW[*]:-}"
  printf '  cask:    %s\n' "${PROFILE_CASKS[*]:-}"
  printf '  mason:   %s\n' "${PROFILE_MASON[*]}"
  printf '  totals:  apt %s  brew %s  cask %s  mason %s  parsers %s  links %s  steps %s\n' \
    "${#PROFILE_APT[@]}" "${#PROFILE_BREW[@]}" "${#PROFILE_CASKS[@]}" \
    "${#PROFILE_MASON[@]}" "${#PROFILE_PARSERS[@]}" \
    "${#PROFILE_LINKS[@]}" "${#PROFILE_STEPS[@]}"
}

# Link every declared repo path into place. Destinations are absolute: they are
# expanded when the block is sourced.
feature_apply_links() {
  local entry source destination

  for entry in "${PROFILE_LINKS[@]}"; do
    source="${entry%%|*}"
    destination="${entry#*|}"

    # Blocks write $HOME/... which is already absolute by the time it is read;
    # a literal ~/ prefix is normalised here for hand-written entries.
    destination="${destination/#\~/$HOME}"

    link "$DOTFILES_DIR/$source" "$destination"
  done
}

# Append rc content to a shell rc file inside a marked region, so a later run
# updates it in place and it can be removed as a unit. Anything outside the
# markers is left alone.
#
# The content arrives on stdin and is checked with `bash -n` first: a syntax
# error here would break every new shell, which is the worst place in this repo
# to let one through.
append_rc_text() {
  local name="$1" rc_file="$2"
  local content start end current tmp_file body_file

  content="$(cat)"

  if [[ -z "$content" ]]; then
    log_error "rc content for '$name' is empty"
    return 1
  fi

  if ! bash -n < <(printf '%s\n' "$content"); then
    log_error "rc content for '$name' is not valid bash; refusing to write it"
    return 1
  fi

  start="# >>> dotfiles: ${name} >>>"
  end="# <<< dotfiles: ${name} <<<"

  [[ -f "$rc_file" ]] || : >"$rc_file" || { log_error "cannot create $rc_file"; return 1; }

  current="$(awk -v s="$start" -v e="$end" 'f && $0 != e {print} $0 == s {f = 1} $0 == e {f = 0}' "$rc_file")"

  if [[ -z "$current" ]] && ! grep -qxF -- "$start" "$rc_file"; then
    {
      printf '\n%s\n' "$start"
      printf '%s\n' "$content"
      printf '%s\n' "$end"
    } >>"$rc_file"
    log_ok "rc: added $name to $rc_file"
    return 0
  fi

  if [[ "$current" == "$content" ]]; then
    log_skip "rc: $name already current in $rc_file"
    return 0
  fi

  body_file="$(mktemp)"
  tmp_file="$(mktemp)"
  printf '%s\n' "$content" >"$body_file"

  awk -v s="$start" -v e="$end" -v src="$body_file" '
    $0 == s {
      print
      while ((getline line < src) > 0) print line
      close(src)
      skipping = 1
      next
    }
    $0 == e { skipping = 0 }
    skipping { next }
    { print }
  ' "$rc_file" >"$tmp_file" || {
    rm -f "$tmp_file" "$body_file"
    log_error "could not rewrite $rc_file"
    return 1
  }

  mv "$tmp_file" "$rc_file"
  rm -f "$body_file"
  log_ok "rc: updated $name in $rc_file"
}

# apply_profile <profile> [check]
#
# Phases: validate, resolve, packages (one call, chosen by the platform), links, steps,
# then the report. A block whose tool needs everything else installed prepares it
# through its own hook after the steps, not here.
apply_profile() {
  local profile="$1" mode="${2:-}" step

  manifest_validate "$profile" || return 1
  resolve_profile "$profile" || return 1

  log_info "profile: $profile (${CPU_ARCHITECTURE:-unknown architecture})"

  if [[ "$mode" == "check" ]]; then
    profile_report
    return 0
  fi

  # One package phase, chosen by the platform: the same block list feeds apt on the
  # Debian family and Homebrew on macOS.
  if is_macos; then
    # Steps below shell out to brew-installed tools (gh, bat, tmux, nvim), so the
    # prefix has to be on PATH even when this was called without the prelude.
    brew_export_path || true
    install_brew_packages
  else
    install_apt_packages "${PROFILE_APT[@]}"
  fi
  feature_apply_links

  for step in "${PROFILE_STEPS[@]}"; do
    "$step" || return 1
  done

  # One editor session, after every step, so the tools it requests are installed
  # with every runtime already on PATH. A block provides this hook; without one
  # the profile simply has no editor to prepare.
  if declare -F editor_bootstrap >/dev/null; then
    if ((SKIP_BOOTSTRAP)); then
      log_skip "bootstrap skipped; the first launch installs plugins, parsers and Mason tools"
    else
      editor_bootstrap || return 1
    fi
  fi

  profile_report
}

# --- installer entry point ------------------------------------------------------
# Every installer is the same script: parse the modes they all accept, validate the
# profile against the manifest, compute the one value the runner cannot, and apply.
# What differs per platform is the prelude — a package manager cannot install
# itself — so an installer defines installer_prelude() and this calls it before the
# profile runs, rather than each entry point keeping its own copy of this loop.
installer_usage() {
  local default="$1"

  log_info "usage: ${0##*/} [--profile <name>] [--no-bootstrap] [--check]"
  log_info "profiles: ${PROFILE_NAMES[*]} (default: $default)"
}

installer_main() {
  local default="$1"
  shift

  # Before anything else, and with the script's own arguments: on a macOS shell this
  # re-execs the installer under a newer bash.
  require_bash4 "$@" || return 1

  local check=0 profile="$default"

  while (($# > 0)); do
    case "$1" in
    --profile)
      if (($# < 2)); then
        log_error "--profile needs a value"
        installer_usage "$default"
        return 1
      fi
      profile="$2"
      shift
      ;;
    --profile=*) profile="${1#*=}" ;;
    --check) check=1 ;;
    --no-bootstrap) SKIP_BOOTSTRAP=1 ;;
    -h | --help)
      installer_usage "$default"
      return 0
      ;;
    *)
      log_error "unknown option: $1"
      installer_usage "$default"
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

  if declare -F installer_prelude >/dev/null; then
    installer_prelude || return 1
  fi

  apply_profile "$profile"
}

# Load every block file once, here: a profile's steps are called by name and the
# manifest rules inspect the arrays blocks declare, so both need the files sourced
# before anything else runs. A block that fails to load is remembered instead of
# reported — the profile has not been validated yet, and that is where a broken
# repository should be summarised in one place.
LOADED_BLOCK_ERRORS=()

load_feature_blocks() {
  local file

  for file in "$DOTFILES_DIR"/features/*.sh; do
    [[ -f "$file" ]] || continue
    # shellcheck source=/dev/null
    if ! source "$file"; then
      LOADED_BLOCK_ERRORS+=("features/${file##*/} failed to load")
    fi
  done
}

load_feature_blocks
