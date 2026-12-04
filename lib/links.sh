# shellcheck shell=bash
# Placing repository files on disk: idempotent symlinks, and the link phase of a profile.

# Link $src into $dst if $dst is absent. Never overwrites existing paths:
#   - $dst already a symlink to $src            -> ok
#   - $dst a symlink to something else          -> skip (reported)
#   - $dst exists as a real file/dir            -> skip (reported)
# Link a repository path into place: $1 source, $2 destination, and "system" as $3
# when the destination is outside this user's home and every probe and write has to
# go through $SUDO. An existing symlink that already points at the source is left
# alone; anything else in the way is never overwritten — the run says so and carries
# on, because one unlinked config is not a failed install.
link() {
  local src="$1"
  local dst="$2"
  local escalate="${3:-user}"
  local suffix=""
  local target
  local -a run=(command)

  [[ "$escalate" == system ]] && {
    run=("${SUDO[@]}")
    suffix=" (via sudo)"
  }

  if [[ ! -e "$src" ]]; then
    log_error "link source does not exist: $src"
    return 1
  fi

  if "${run[@]}" test -L "$dst"; then
    target="$("${run[@]}" readlink "$dst")"
    if [[ "$target" == "$src" ]]; then
      log_ok "$dst already linked"
    else
      log_skip "$dst symlinks to $target (not the repo)"
    fi
    return 0
  fi

  if "${run[@]}" test -e "$dst"; then
    log_skip "$dst exists and is not a symlink; repo config not applied"
    return 0
  fi

  "${run[@]}" mkdir -p "$(dirname "$dst")"
  "${run[@]}" ln -s "$src" "$dst"
  log_ok "linked: $dst -> $src$suffix"
}

# The escalating form under the name the Arch installer still calls it by.
link_system() {
  link "$1" "$2" system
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
