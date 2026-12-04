# shellcheck shell=bash
# Checking a profile before anything is installed: one function, every rule.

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
