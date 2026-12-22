# shellcheck shell=bash
# Placing repository files on disk: idempotent symlinks, and the link phase of a profile.

# Where Omarchy seeds a config from, if it does: $OMARCHY_PATH/config/<rel> (what
# Omarchy installs) or /etc/skel/.config/<rel> (what a fresh home is copied from).
omarchy_stock_path() {
  local dst="$1" rel candidate

  case "$dst" in
  "$HOME"/.config/*) rel="${dst#"$HOME"/.config/}" ;;
  *) return 1 ;;
  esac

  for candidate in "${OMARCHY_PATH:-/usr/share/omarchy}/config/$rel" "/etc/skel/.config/$rel"; do
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

# Whether $1 is Omarchy's untouched stock: identical to the seeded copy. A
# directory may differ only in lazy-lock.json, which the editor rewrites on its
# first run; symlinks are compared as symlinks.
omarchy_stock_match() {
  local dst="$1" stock

  stock="$(omarchy_stock_path "$dst")" || return 1

  if [[ -d "$dst" && ! -L "$dst" ]]; then
    diff -rq --no-dereference --exclude=lazy-lock.json "$dst" "$stock" >/dev/null 2>&1
  else
    cmp -s "$dst" "$stock"
  fi
}

# Link $src into $dst if $dst is absent. Never overwrites existing paths:
#   - $dst already a symlink to $src            -> ok
#   - $dst a symlink to something else          -> skip (reported)
#   - $dst exists as a real file/dir            -> skip (reported)
#   - $dst is Omarchy's untouched stock (Omarchy only) -> moved to $dst.omarchy-stock
#     and linked; a path that differs from stock is never touched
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
    # An untouched Omarchy stock config is moved aside and ours links over it;
    # anything that differs from stock is the user's and stays untouched.
    if is_omarchy && omarchy_stock_match "$dst"; then
      if [[ -e "$dst.omarchy-stock" || -L "$dst.omarchy-stock" ]]; then
        log_warn "$dst is Omarchy's stock config, but $dst.omarchy-stock already exists; not replacing"
        return 0
      fi
      mv "$dst" "$dst.omarchy-stock"
      log_info "moved Omarchy stock $dst to $dst.omarchy-stock"
    else
      log_skip "$dst exists and is not a symlink; repo config not applied"
      return 0
    fi
  fi

  "${run[@]}" mkdir -p "$(dirname "$dst")"
  "${run[@]}" ln -s "$src" "$dst"
  log_ok "linked: $dst -> $src$suffix"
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
