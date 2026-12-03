#!/usr/bin/env bash

if command -v eza >/dev/null 2>&1; then
  echo "Installing eza themes"

  CONFIG_DIR="$HOME/.config/eza"
  THEMES_DIR="$HOME/dotfiles/themes-install/eza"

  mkdir -p "$CONFIG_DIR"
  cat "$THEMES_DIR/catppuccin/macchiato/catppuccin-macchiato-blue.yml" >"$CONFIG_DIR/theme.yml"

  unset LS_COLORS
fi

exit 0
