# shellcheck shell=bash disable=SC2034
# bat, packaged by Debian as batcat, with the four Catppuccin themes.
feature_bat_apt=(
  bat
)

feature_bat_brew=(
  bat
)

# --- steps --------------------------------------------------------------------

# bat's config directory is discovered from the binary because Debian's package
# calls it `batcat`. The four Catppuccin flavours are fetched once and its cache
# rebuilt so the names resolve.
install_bat_theme() {
  local bat_bin config_dir themes_dir flavour fetched=0
  local setting="--theme='Catppuccin Mocha'"

  if command -v bat >/dev/null 2>&1; then
    bat_bin="bat"
  elif command -v batcat >/dev/null 2>&1; then
    bat_bin="batcat"
  else
    log_skip "bat is not installed; skipping its themes"
    return 0
  fi

  config_dir="$("$bat_bin" --config-dir)"
  themes_dir="$config_dir/themes"

  if ! run_quietly mkdir -p "$themes_dir"; then
    log_error "could not create $themes_dir"
    return 1
  fi

  for flavour in Latte Frappe Macchiato Mocha; do
    [[ -f "$themes_dir/Catppuccin ${flavour}.tmTheme" ]] && continue

    if ! run_quietly curl -fsSL \
      "https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20${flavour}.tmTheme" \
      -o "$themes_dir/Catppuccin ${flavour}.tmTheme"; then
      log_error "could not download the Catppuccin $flavour theme for bat"
      return 1
    fi
    fetched=1
  done

  run_quietly "$bat_bin" cache --build ||
    log_warn "bat cache rebuild failed; the themes may not be listed yet"

  if [[ "$(cat "$config_dir/config" 2>/dev/null)" != "$setting" ]]; then
    printf '%s\n' "$setting" >"$config_dir/config"
  fi

  if ((fetched)); then
    log_ok "bat themes installed (Catppuccin Latte, Frappe, Macchiato, Mocha)"
  else
    log_ok "bat themes already installed in $themes_dir"
  fi
}

bat_rc() {
  local rc_file="${1:-$(rc_default)}"
  append_rc_text bat "$rc_file" <<'EOF'
# Debian packages bat as batcat, which does not clash with bacula's bat.
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
  alias bat='batcat'
fi
EOF
}

feature_bat_steps=(
  install_bat_theme
  bat_rc
)
