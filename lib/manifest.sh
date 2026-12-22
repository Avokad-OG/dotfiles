# shellcheck shell=bash
# Reading the manifest: what a block declares, which blocks a profile lists, and the
# resolved lists every phase consumes.
#
# Block names may contain hyphens; the arrays inside a block use underscores:
# block "neovim-node" -> feature_neovim_node_apt.

FEATURE_KEYS=(apt brew pacman cask mason parsers links requires steps)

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
# a block name that prefixes another must not report the neighbour's arrays as
# unknown.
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

# Turn a validated profile into the lists the phases consume.
# Print every entry the profile's blocks declare under $key, one per line, in
# profile order and without repeats: the first block to declare a name keeps it.
# The five lists that are only names — brew, cask, parsers, links, steps — are
# collected here; apt, pacman and mason carry rules of their own and stay explicit below.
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
  local -A apt_owner=() pacman_owner=() mason_bin=() seen_apt=() seen_pacman=() seen_mason=()
  local block entry tool bin

  PROFILE="$profile"
  mapfile -t blocks < <(profile_blocks "$profile") || return 1

  PROFILE_BLOCKS=("${blocks[@]}")
  PROFILE_APT=()
  PROFILE_BREW=()
  PROFILE_PACMAN=()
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

    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      if [[ -n "${pacman_owner[$entry]:-}" && "${pacman_owner[$entry]}" != "$block" ]]; then
        log_warn "$entry is claimed by both ${pacman_owner[$entry]} and $block"
      fi
      pacman_owner[$entry]="$block"
      [[ -n "${seen_pacman[$entry]:-}" ]] && continue
      seen_pacman[$entry]=1
      PROFILE_PACMAN+=("$entry")
    done < <(feature_entries "$block" pacman)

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
  printf '  manager: %s\n' "$(package_manager)"
  printf '  blocks:  %s\n' "${PROFILE_BLOCKS[*]}"

  for block in "${PROFILE_BLOCKS[@]}"; do
    # Each platform sees only the package column it installs through.
    if is_omarchy; then
      printf '  %-16s pacman %-2s mason %-2s parsers %-2s links %-2s steps %-2s\n' \
        "$block" "$(feature_entries "$block" pacman | grep -c . || true)" \
        "$(feature_entries "$block" mason | grep -c . || true)" \
        "$(feature_entries "$block" parsers | grep -c . || true)" \
        "$(feature_entries "$block" links | grep -c . || true)" \
        "$(feature_entries "$block" steps | grep -c . || true)"
    else
      apt="$(feature_entries "$block" apt | grep -c . || true)"
      brew="$(feature_entries "$block" brew | grep -c . || true)"
      cask="$(feature_entries "$block" cask | grep -c . || true)"
      printf '  %-16s apt %-2s brew %-2s cask %-2s mason %-2s parsers %-2s links %-2s steps %-2s\n' \
        "$block" "$apt" "$brew" "$cask" \
        "$(feature_entries "$block" mason | grep -c . || true)" \
        "$(feature_entries "$block" parsers | grep -c . || true)" \
        "$(feature_entries "$block" links | grep -c . || true)" \
        "$(feature_entries "$block" steps | grep -c . || true)"
    fi
  done

  # Inactive lists are printed as empty so the report shows which package manager
  # this profile uses instead of leaving the reader to infer it.
  printf '  apt:     %s\n' "${PROFILE_APT[*]:-}"
  printf '  brew:    %s\n' "${PROFILE_BREW[*]:-}"
  printf '  cask:    %s\n' "${PROFILE_CASKS[*]:-}"
  if is_omarchy; then
    printf '  pacman:  %s\n' "${PROFILE_PACMAN[*]:-}"
  fi
  printf '  mason:   %s\n' "${PROFILE_MASON[*]}"
  if is_omarchy; then
    printf '  totals:  pacman %s  mason %s  parsers %s  links %s  steps %s\n' \
      "${#PROFILE_PACMAN[@]}" "${#PROFILE_MASON[@]}" \
      "${#PROFILE_PARSERS[@]}" "${#PROFILE_LINKS[@]}" "${#PROFILE_STEPS[@]}"
  else
    printf '  totals:  apt %s  brew %s  cask %s  mason %s  parsers %s  links %s  steps %s\n' \
      "${#PROFILE_APT[@]}" "${#PROFILE_BREW[@]}" "${#PROFILE_CASKS[@]}" \
      "${#PROFILE_MASON[@]}" "${#PROFILE_PARSERS[@]}" \
      "${#PROFILE_LINKS[@]}" "${#PROFILE_STEPS[@]}"
  fi
}
