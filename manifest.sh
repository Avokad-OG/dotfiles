# shellcheck shell=bash disable=SC2034
# Feature manifest — the one place a profile's blocks are chosen.
#
# Data only: sourced by lib.sh, never executed.
#
# Each block name maps to features/<name>.sh. Inside that file the contribution
# arrays use the same name with hyphens turned into underscores:
#   block "neovim-node"  ->  feature_neovim_node_apt, _mason, ...
#
# Order is execution order and dependency order. A block may only require blocks
# that appear earlier in the same profile.
#
# Phase 1 carries the Neovim family only. Starship, font, tmux, gh and the shell
# tools become blocks in Phase 2.

PROFILE_REGULAR=(
  neovim
  neovim-node
  neovim-dotnet
  neovim-lua
  neovim-python
)

PROFILE_MINIMAL=(
  neovim
)
