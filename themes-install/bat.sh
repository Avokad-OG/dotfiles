#!/usr/bin/env bash

# Manually install after install.sh or install-nvim-ubuntu.sh

if command -v bat >/dev/null 2>&1; then
  BATCMD="bat"
fi

if command -v batcat >/dev/null 2>&1; then
  BATCMD="batcat"
fi

BAT_CONFIG_DIR="$($BATCMD --config-dir)"
BAT_THEMES_DIR="$BAT_CONFIG_DIR/themes"

# install and configure bat themes
mkdir -p "$BAT_THEMES_DIR"

wget -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Latte.tmTheme
wget -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Frappe.tmTheme
wget -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Macchiato.tmTheme
wget -P "$BAT_THEMES_DIR" https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Mocha.tmTheme

"$BATCMD" cache --build

echo '--theme="Catppuccin Mocha"' >"$BAT_CONFIG_DIR/config"
