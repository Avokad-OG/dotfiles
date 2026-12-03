#!/usr/bin/env bash
# Shared helpers for all per-OS installer scripts.
#
# The caller must set DOTFILES_DIR before sourcing this file. Debian-based
# helpers additionally expect CPU_ARCHITECTURE to be set to x86_64 or arm64.
# Never overwrites existing paths; safe to re-run.

SUDO=()
DOTNET_DIR="${DOTNET_DIR:-$HOME/.dotnet}"
DOTNET_VERSION="${DOTNET_VERSION:-10.0.400}"
LUA_VERSION="${LUA_VERSION:-5.4}"
LUA_ROCKS_BIN="${LUA_ROCKS_BIN:-$HOME/.luarocks/bin}"
NEOVIM_VERSION="${NEOVIM_VERSION:-0.12.5}"
NEOVIM_INSTALL_ROOT="${NEOVIM_INSTALL_ROOT:-/opt}"
NERD_FONT_URL="${NERD_FONT_URL:-https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.tar.xz}"
DOTNET_INSTALLER_URL="${DOTNET_INSTALLER_URL:-https://dot.net/v1/dotnet-install.sh}"
HOMEBREW_INSTALLER_URL="${HOMEBREW_INSTALLER_URL:-https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh}"
TPM_REPOSITORY="${TPM_REPOSITORY:-https://github.com/tmux-plugins/tpm}"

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
      log_ok "$dst already linked to repo"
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
      log_ok "$dst already linked to repo"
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

  log_info "requesting administrator access"
  if ! sudo -v; then
    log_error "sudo authentication failed"
    return 1
  fi

  SUDO=(sudo)
}

# Ask for root only when a step actually needs it: anything writing inside $HOME
# never gets here.
require_sudo() {
  ((${#SUDO[@]})) && return 0
  [[ $EUID -eq 0 ]] && return 0
  prepare_sudo
}

# Link the dotfiles shared by all user-level installers. .gitignore is not
# linked because it is repository metadata, not a user configuration file.
link_common_dotfiles() {
  link "$DOTFILES_DIR/.markdownlint-cli2.jsonc" \
    "$HOME/.markdownlint-cli2.jsonc"
  link "$DOTFILES_DIR/.prettierrc.json" \
    "$HOME/.prettierrc.json"
  link "$DOTFILES_DIR/.config/nvim" \
    "$HOME/.config/nvim"
  link "$DOTFILES_DIR/.config/tmux" \
    "$HOME/.config/tmux"
  link "$DOTFILES_DIR/.config/git/config" \
    "$HOME/.config/git/config"
  link "$DOTFILES_DIR/.config/wezterm/wezterm.lua" \
    "$HOME/.config/git/wezterm.lua"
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

  require_sudo
  log_info "installing apt packages: ${to_install[*]}"
  run_quietly "${SUDO[@]}" apt-get update
  run_quietly "${SUDO[@]}" apt-get install -y "${to_install[@]}"
}

upgrade_apt_packages() {
  if ! apt-get -s upgrade 2>&1 | grep -q '^Inst'; then
    log_skip "no apt upgrades available; skipping upgrade"
    return 0
  fi
  log_info "upgrading apt packages"
  run_quietly "${SUDO[@]}" apt-get upgrade -y
}

# The managed Neovim's path and presence are decided by features/neovim.sh, so
# a copy that merely sits on PATH cannot shadow the pinned install.

tmux_present() {
  command -v tmux >/dev/null 2>&1
}

install_nerd_font() {
  # Same font as macOS (Brewfile: font-meslo-lg-nerd-font cask).
  local font_family="MesloLGM Nerd Font"
  local font_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/MesloLGMNerdFont"
  local tmp_file

  if command -v fc-list >/dev/null 2>&1 &&
    fc-list : family | grep -Fqi "$font_family"; then
    log_ok "$font_family is already installed"
    return 0
  fi

  if [[ -n "$(find "$font_dir" -type f \( -name '*.ttf' -o -name '*.otf' \) \
    -print -quit 2>/dev/null)" ]]; then
    log_ok "font files already exist in $font_dir"
    run_quietly fc-cache -f "$font_dir"
    return 0
  fi

  log_info "installing $font_family"
  tmp_file="$(mktemp)"

  if ! run_quietly curl -fL \
    "$NERD_FONT_URL" \
    -o "$tmp_file"; then
    rm -f "$tmp_file"
    return 1
  fi

  if ! run_quietly mkdir -p "$font_dir" ||
    ! run_quietly tar -xJf "$tmp_file" -C "$font_dir"; then
    rm -f "$tmp_file"
    return 1
  fi

  rm -f "$tmp_file"
  run_quietly fc-cache -f
  log_ok "$font_family installed"
}

# The Neovim release download lives in features/neovim.sh with the block that
# owns it.

install_tmux() {
  if tmux_present; then
    log_ok "tmux already installed ($(command -v tmux))"
    return 0
  fi

  log_info "tmux: not installed, installing"
  install_apt_packages tmux

  if ! tmux_present; then
    log_error "tmux did not install"
    return 1
  fi

  log_ok "tmux installed ($(command -v tmux))"
}

# Add the per-user PATH exports the Linux installers produce to ~/.bashrc:
#   - the .NET SDK (installed with --no-path to $DOTNET_DIR) and its
#     per-user global tools directory ($HOME/.dotnet/tools)
#   - luacheck, installed with `luarocks --local` to $LUA_ROCKS_BIN
#   - the Neovim release tarball at $NEOVIM_INSTALL_ROOT/nvim-linux-$CPU_ARCHITECTURE/bin
# Idempotent: each missing line is appended once; existing lines are preserved.
setup_bashrc() {
  local bashrc="$HOME/.bashrc"
  local nvim_bin="${NEOVIM_INSTALL_ROOT}/nvim-linux-${CPU_ARCHITECTURE}/bin"
  local line
  local added=0
  local -a lines

  lines=(
    '# dotfiles installer: .NET SDK, luacheck, nvim PATH'
    "export DOTNET_ROOT=\"$DOTNET_DIR\""
    "export PATH=\"\$PATH:$DOTNET_DIR\""
    "export PATH=\"\$PATH:$HOME/.dotnet/tools\""
    "export PATH=\"\$PATH:$LUA_ROCKS_BIN\""
    "export PATH=\"\$PATH:$nvim_bin\""
  )

  if [[ ! -f "$bashrc" ]]; then
    : >"$bashrc"
    log_info "created $bashrc"
  fi

  for line in "${lines[@]}"; do
    if ! grep -qxF -- "$line" "$bashrc"; then
      printf '%s\n' "$line" >>"$bashrc"
      added=1
    fi
  done

  if ((added)); then
    log_ok "added PATH exports to $bashrc"
  else
    log_skip "$bashrc already configured; no changes made"
  fi
}

# Append a one-line gh() wrapper to a shell rc so `gh auth login` and
# `gh auth setup-git` write git credentials into the untracked
# ~/.config/git/config.local (which the tracked ~/.config/git/config
# includes) instead of the tracked file. Idempotent.
setup_gh_rc() {
  local rc_file="$1"
  local line
  local added=0
  local -a lines

  lines=(
    '# dotfiles installer: keep gh git-credential writes in config.local'
    'gh() { GIT_CONFIG_GLOBAL="$HOME/.config/git/config.local" command gh "$@"; }'
  )

  if [[ ! -f "$rc_file" ]]; then
    : >"$rc_file"
    log_info "created $rc_file"
  fi

  for line in "${lines[@]}"; do
    if ! grep -qxF -- "$line" "$rc_file"; then
      printf '%s\n' "$line" >>"$rc_file"
      added=1
    fi
  done

  if ((added)); then
    log_ok "added gh wrapper to $rc_file"
  else
    log_skip "$rc_file already routes gh to config.local"
  fi
}

# Offer to log into GitHub now. When confirmed, run `gh auth login` with
# GIT_CONFIG_GLOBAL pointed at the untracked config.local so the credential
# helper lands there rather than in the tracked config. Safe when stdin is not
# a terminal: it skips instead of hanging.
prompt_gh_auth_login() {
  local answer

  if ! command -v gh >/dev/null 2>&1; then
    log_warn "gh is not installed; skipping gh auth login"
    return 0
  fi

  printf '\nWould you like to run `gh auth login` now? (y/N) '
  read -r answer || true
  case "$answer" in
  y | Y | yes | YES | Yes)
    GIT_CONFIG_GLOBAL="$HOME/.config/git/config.local" gh auth login
    ;;
  *)
    log_skip "skipping gh auth login"
    ;;
  esac
}

# npm, luacheck and the .NET SDK are installed by the feature blocks that own
# them: features/neovim.sh and features/neovim-dotnet.sh.

# Install the Tmux Plugin Manager without overwriting an existing path.
# The tmux configuration expects TPM at this exact location.
install_tpm() {
  local tpm_dir="$HOME/.config/tmux/plugins/tpm"
  local plugin_dir
  local tmp_dir

  if [[ -f "$tpm_dir/tpm" ]]; then
    log_ok "TPM already installed"
    return 0
  fi

  if [[ -e "$tpm_dir" || -L "$tpm_dir" ]]; then
    log_error "TPM path exists but is not a valid installation: $tpm_dir"
    return 1
  fi

  if ! command -v git >/dev/null 2>&1; then
    log_error "git is required to install TPM"
    return 1
  fi

  plugin_dir="$(dirname "$tpm_dir")"
  mkdir -p "$plugin_dir"
  tmp_dir="$(mktemp -d "$plugin_dir/.tpm-install.XXXXXX")"

  if ! git clone --depth=1 "$TPM_REPOSITORY" \
    "$tmp_dir/tpm"; then
    rm -rf "$tmp_dir"
    log_error "TPM installation failed"
    return 1
  fi

  if [[ -e "$tpm_dir" || -L "$tpm_dir" ]]; then
    rm -rf "$tmp_dir"
    log_error "TPM path appeared during installation: $tpm_dir"
    return 1
  fi

  if ! mv "$tmp_dir/tpm" "$tpm_dir"; then
    rm -rf "$tmp_dir"
    log_error "could not finalize TPM installation"
    return 1
  fi

  rm -rf "$tmp_dir"
  log_ok "TPM installed; press the tmux prefix followed by Shift-I to install plugins"
}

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

FEATURE_KEYS=(apt mason parsers links requires steps)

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

  for block in "${blocks[@]}"; do
    file="$(feature_path "$block")"

    if [[ ! -f "$file" ]]; then
      errors+=("block '$block' has no file: features/$block.sh")
      continue
    fi

    # shellcheck source=/dev/null
    if ! source "$file"; then
      errors+=("features/$block.sh failed to load")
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
resolve_profile() {
  local profile="$1"
  local -a blocks=()
  local -A apt_owner=() mason_bin=() seen_apt=() seen_mason=()
  local -A seen_parser=() seen_link=() seen_step=()
  local block entry tool bin

  PROFILE="$profile"
  mapfile -t blocks < <(profile_blocks "$profile") || return 1

  PROFILE_BLOCKS=("${blocks[@]}")
  PROFILE_APT=()
  PROFILE_MASON=()
  PROFILE_MASON_BINS=()
  PROFILE_PARSERS=()
  PROFILE_LINKS=()
  PROFILE_STEPS=()

  for block in "${blocks[@]}"; do
    # shellcheck source=/dev/null
    source "$(feature_path "$block")"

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

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      [[ -n "${seen_parser[$entry]:-}" ]] && continue
      seen_parser[$entry]=1
      PROFILE_PARSERS+=("$entry")
    done < <(feature_entries "$block" parsers)

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      [[ -n "${seen_link[$entry]:-}" ]] && continue
      seen_link[$entry]=1
      PROFILE_LINKS+=("$entry")
    done < <(feature_entries "$block" links)

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      [[ -n "${seen_step[$entry]:-}" ]] && continue
      seen_step[$entry]=1
      PROFILE_STEPS+=("$entry")
    done < <(feature_entries "$block" steps)
  done

  return 0
}

profile_report() {
  local block count

  echo "profile: $PROFILE"
  printf '  blocks:  %s\n' "${PROFILE_BLOCKS[*]}"

  for block in "${PROFILE_BLOCKS[@]}"; do
    count="$(feature_entries "$block" apt | grep -c . || true)"
    printf '  %-16s apt %-2s mason %-2s parsers %-2s links %-2s steps %-2s\n' \
      "$block" "$count" \
      "$(feature_entries "$block" mason | grep -c . || true)" \
      "$(feature_entries "$block" parsers | grep -c . || true)" \
      "$(feature_entries "$block" links | grep -c . || true)" \
      "$(feature_entries "$block" steps | grep -c . || true)"
  done

  printf '  apt:     %s\n' "${PROFILE_APT[*]}"
  printf '  mason:   %s\n' "${PROFILE_MASON[*]}"
  printf '  totals:  apt %s  mason %s  parsers %s  links %s  steps %s\n' \
    "${#PROFILE_APT[@]}" "${#PROFILE_MASON[@]}" "${#PROFILE_PARSERS[@]}" \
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

# apply_profile <regular|minimal> [check]
#
# Phases: validate, resolve, then apt (one call), links, steps and the report.
# The shared Neovim bootstrap becomes the last phase in Phase 3.
apply_profile() {
  local profile="$1" mode="${2:-}" step

  manifest_validate "$profile" || return 1
  resolve_profile "$profile" || return 1

  log_info "profile: $profile (${CPU_ARCHITECTURE:-unknown architecture})"

  if [[ "$mode" == "check" ]]; then
    profile_report
    return 0
  fi

  install_apt_packages "${PROFILE_APT[@]}"
  feature_apply_links

  for step in "${PROFILE_STEPS[@]}"; do
    "$step" || return 1
  done

  profile_report
}

# Load every block file. Blocks define their own step functions, and the
# installers that are not wired to apply_profile yet still call some of them by
# name, so they have to exist as soon as lib.sh is sourced.
load_feature_blocks() {
  local file

  for file in "$DOTFILES_DIR"/features/*.sh; do
    [[ -f "$file" ]] || continue
    # shellcheck source=/dev/null
    source "$file"
  done
}

load_feature_blocks
