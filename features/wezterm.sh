# shellcheck shell=bash disable=SC2034
# The WezTerm config, for machines that have a GUI. WezTerm reads
# ~/.config/wezterm/wezterm.lua, which is where this link points.
feature_wezterm_links=(
  ".config/wezterm/wezterm.lua|$HOME/.config/wezterm/wezterm.lua"
)
