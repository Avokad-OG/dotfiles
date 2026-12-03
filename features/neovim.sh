# shellcheck shell=bash disable=SC2034
# The editor itself: the binary, its config link, every parser, and the Mason
# tools that ship as prebuilt binaries.
#
# Parsers need only a C compiler — `gcc` provides /usr/bin/cc, which is what the
# parser build probes for — so the block carries no build toolchain beyond it.
#
# `tree-sitter-cli=tree-sitter` records that the package and its binary differ in
# name; the runner keeps the two lists in step from this one entry.

feature_neovim_requires=()

feature_neovim_apt=(
  git
  gcc
  curl
  unzip
  ripgrep
)

feature_neovim_mason=(
  stylua
  shfmt
  lua-language-server
  shellcheck
  marksman
  lemminx
  tree-sitter-cli=tree-sitter
)

feature_neovim_parsers=(
  bash
  c
  c_sharp
  diff
  html
  javascript
  jsdoc
  json
  lua
  luadoc
  luap
  markdown
  markdown_inline
  printf
  python
  query
  regex
  sql
  toml
  tsx
  typescript
  vim
  vimdoc
  xml
  yaml
)

feature_neovim_links=(
  ".config/nvim|$HOME/.config/nvim"
)

feature_neovim_steps=(
  neovim_install
  neovim_link_bin
)

# Install the pinned Neovim. The regular profile owns a system-wide copy under
# /opt (sudo); the minimal profile keeps everything in $HOME.
neovim_install() {
  case "${PROFILE:-}" in
  regular)
    NEOVIM_INSTALL_ROOT="${NEOVIM_INSTALL_ROOT:-/opt}" install_nvim
    ;;
  minimal)
    (
      SUDO=()
      NEOVIM_INSTALL_ROOT="${NEOVIM_INSTALL_ROOT:-$HOME/.local/opt}" install_nvim
    )
    ;;
  *)
    printf 'Error: neovim_install does not know profile: %s\n' "${PROFILE:-<unset>}" >&2
    return 1
    ;;
  esac
}

# Only the minimal profile needs a ~/.local/bin entry point; the regular profile
# reaches its copy through the PATH block it appends to the shell rc.
neovim_link_bin() {
  case "${PROFILE:-}" in
  regular) return 0 ;;
  minimal)
    local architecture
    architecture="$(cpu_architecture)" || return 1
    link "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}/bin/nvim" "$HOME/.local/bin/nvim"
    ;;
  *)
    printf 'Error: neovim_link_bin does not know profile: %s\n' "${PROFILE:-<unset>}" >&2
    return 1
    ;;
  esac
}
