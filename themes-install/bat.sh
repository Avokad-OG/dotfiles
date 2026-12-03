#!/usr/bin/env bash

# Manually install after install.sh or install-nvim-ubuntu.sh

if command -v bat >/dev/null 2>&1; then
  BATCMD="bat"
fi

if command -v batcat >/dev/null 2>&1; then
  BATCMD="batcat"
fi

if [[ -n "$BATCMD" ]]; then
  echo "Installing bat themes"

  BAT_CONFIG_DIR="$($BATCMD --config-dir)"
  BAT_THEMES_DIR="$BAT_CONFIG_DIR/themes"
  THEME="Catppuccin Mocha"

  # install and configure bat themes
  echo $"Creating $BAT_THEMES_DIR directory"
  mkdir -p "$BAT_THEMES_DIR"

  echo "Downloading themes"
  wget -q -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Latte.tmTheme
  wget -q -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Frappe.tmTheme
  wget -q -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Macchiato.tmTheme
  wget -q -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Mocha.tmTheme

  echo "building bat cache"
  "$BATCMD" cache --build

  echo "Bat themes installed"
  echo --theme="'$THEME'" >"$BAT_CONFIG_DIR/config"
  echo "Bat '$THEME' theme set up"
fi
