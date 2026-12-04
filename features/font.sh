# shellcheck shell=bash disable=SC2034
# The terminal font, client-side only: without it Neovim runs fine and icons
# render as boxes. fontconfig provides fc-cache and xz-utils the .tar.xz archive.
feature_font_apt=(
  fontconfig
  xz-utils
)

feature_font_cask=(
  font-meslo-lg-nerd-font
)

install_nerd_font() {
  # Same font as macOS (Brewfile: font-meslo-lg-nerd-font cask).
  # Homebrew owns this on macOS, so the download would shadow a managed install.
  if is_macos; then
    log_skip "the font comes from the Homebrew cask on macOS"
    return 0
  fi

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

feature_font_steps=(
  install_nerd_font
)
