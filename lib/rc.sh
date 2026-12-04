# shellcheck shell=bash
# Writing shell rc regions: marked, updated in place, and removable as a unit.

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
