# shellcheck shell=bash
# Running a profile phase by phase, and the entry point every installer shares.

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

  # One package phase, provided by this platform's installer: the runner does not know
  # which package manager exists, only that the profile's lists are resolved by now.
  if ! declare -F install_packages >/dev/null; then
    log_error "this installer defines no install_packages hook"
    return 1
  fi
  install_packages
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
