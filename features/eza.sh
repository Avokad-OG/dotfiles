# shellcheck shell=bash disable=SC2034
# eza as ls, themes from the tracked Catppuccin asset.
feature_eza_requires=()

feature_eza_apt=(
  eza
)

feature_eza_mason=()

feature_eza_parsers=()

feature_eza_links=(
  "themes-install/eza/catppuccin/macchiato/catppuccin-macchiato-blue.yml|$HOME/.config/eza/theme.yml"
)

feature_eza_rc=(
  "shell/eza.bash|$HOME/.bashrc"
)

