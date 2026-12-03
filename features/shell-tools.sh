# shellcheck shell=bash disable=SC2034
# The shell tools and their themes: eza, zoxide, fd, fzf, tree and bat.
#
# Ubuntu names two of these binaries differently from upstream (`fdfind`,
# `batcat`), so the aliases that make `fd` and `bat` resolve are appended to the
# shell rc by bash-zsh-addons.sh, not here.

feature_shell_tools_requires=()

feature_shell_tools_apt=(
  eza
  zoxide
  fd-find
  fzf
  tree
  bat
)

feature_shell_tools_mason=()

feature_shell_tools_parsers=()

feature_shell_tools_links=()

# --- steps --------------------------------------------------------------------

# eza takes one theme file, so the tracked Catppuccin Macchiato variant is copied
# into the config directory eza reads at startup.
install_eza_theme() {
  local src="$DOTFILES_DIR/themes-install/eza/catppuccin/macchiato/catppuccin-macchiato-blue.yml"
  local dst="$HOME/.config/eza/theme.yml"

  if [[ ! -f "$src" ]]; then
    log_error "eza theme source missing: $src"
    return 1
  fi

  if cmp -s "$src" "$dst"; then
    log_ok "eza theme already installed ($dst)"
    return 0
  fi

  if ! run_quietly mkdir -p "${dst%/*}" || ! run_quietly cp "$src" "$dst"; then
    log_error "could not install the eza theme into ${dst%/*}"
    return 1
  fi

  log_ok "eza theme installed ($dst)"
}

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

feature_shell_tools_steps=(
  install_eza_theme
  install_bat_theme
)
