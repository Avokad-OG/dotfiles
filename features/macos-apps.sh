# shellcheck shell=bash disable=SC2034
# The graphical applications this machine runs, and the configuration that goes
# with them.
#
# This block exists only in the macOS profile: casks have no Linux equivalent, and
# a cask is an application with a user interface rather than a tool the editor
# shells out to, so it belongs with the machine rather than with a feature.
#
# kitty's configuration is tracked in this repo, so it is linked beside the cask
# that reads it.

feature_macos_apps_brew=(
  tailscale
)

feature_macos_apps_cask=(
  kitty
  visual-studio-code
  1password
  logi-options+
  element
  utm
  chatgpt
)

feature_macos_apps_links=(
  ".config/kitty|$HOME/.config/kitty"
)
