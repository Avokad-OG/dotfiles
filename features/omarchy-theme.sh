# shellcheck shell=bash disable=SC2034
# The Omarchy theme bridge: the repo's palette templates linked into Omarchy's
# user template directory, rendered into the active theme, and the prompt config
# pointed at the rendered file.

feature_omarchy_theme_links=(
  ".config/omarchy/themed/avokad-nvim.lua.tpl|$HOME/.config/omarchy/themed/avokad-nvim.lua.tpl"
  ".config/omarchy/themed/starship.toml.tpl|$HOME/.config/omarchy/themed/starship.toml.tpl"
)

feature_omarchy_theme_requires=(
  neovim
  starship
)

# Re-render the current theme from its templates so the rendered palette and
# prompt config exist (and pick up template edits on a re-run).
omarchy_theme_refresh() {
  local theme_dir="$HOME/.local/state/omarchy/current/theme"

  if ! command -v omarchy >/dev/null 2>&1; then
    log_error "the omarchy command is required to render the theme templates"
    return 1
  fi

  log_info "omarchy theme: refreshing the current theme from its templates"
  if ! run_quietly env OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}" omarchy theme refresh; then
    log_error "omarchy theme refresh failed"
    return 1
  fi

  if [[ ! -f "$theme_dir/avokad-nvim.lua" || ! -f "$theme_dir/starship.toml" ]]; then
    log_error "the theme templates did not render (expected $theme_dir/avokad-nvim.lua and starship.toml)"
    return 1
  fi

  log_ok "theme templates rendered into $theme_dir"
}

# ~/.config/starship.toml points at the rendered config; link() adopts an
# untouched Omarchy stock file and leaves anything else alone.
omarchy_theme_starship_config() {
  link "$HOME/.local/state/omarchy/current/theme/starship.toml" "$HOME/.config/starship.toml" ||
    { log_error "could not link ~/.config/starship.toml to the rendered theme config"; return 1; }
}

feature_omarchy_theme_steps=(
  omarchy_theme_refresh
  omarchy_theme_starship_config
)
