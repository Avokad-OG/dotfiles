# shellcheck shell=bash disable=SC2034
# Mason tools that are built with npm rather than downloaded prebuilt.
#
# The runtime is the reason this is its own block: node must be on PATH before
# the bootstrap runs, and the install is minutes of npm work that can fail
# per-tool. Only a profile that installs Node can carry this block.

feature_neovim_node_requires=(neovim)

feature_neovim_node_apt=(
  nodejs
  npm
)

feature_neovim_node_mason=(
  bash-language-server
  css-lsp
  html-lsp
  json-lsp
  sqlls
  prettierd
  eslint_d
  htmlhint
  jsonlint
  markdownlint-cli2
)

feature_neovim_node_parsers=()

feature_neovim_node_links=()

feature_neovim_node_steps=()
