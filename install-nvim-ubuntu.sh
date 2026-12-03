#!/usr/bin/env bash
# Neovim-only Ubuntu/Debian installer: Neovim + LazyVim with a self-contained
# toolchain. Installs only what the editor itself needs — no tmux, no Node, no
# .NET, no LuaRocks, no Python venv.
#
# What it installs:
#   - system packages (apt): git gcc curl unzip ripgrep fontconfig xz-utils.
#     git is required by lazy.nvim's partial clones; gcc compiles the
#     tree-sitter parsers; curl and unzip are what Mason downloads and extracts
#     with; ripgrep backs live grep; fontconfig and xz-utils serve the font.
#   - the Neovim release tarball, user-local under ~/.local/opt (pinned in
#     lib.sh), symlinked to ~/.local/bin/nvim
#   - the Meslo Nerd Font, user-local
#   - ~/.config/nvim symlinked to this repo's config
#   - LazyVim's plugin set, 7 prebuilt Mason binaries and 24 tree-sitter
#     parsers, installed headlessly on the first run
#   - Starship, from the official release tarball into ~/.local/bin, beside
#     this repo's starship.toml
#
# Writes nothing to /etc. The one shell change is the marked Starship block
# appended to ~/.bashrc; pass --no-starship to leave shells untouched. Asks for
# sudo only when an apt package is actually missing.
#
# Idempotent: safe to re-run; existing files are never overwritten.
# Usage: ./install-nvim-ubuntu.sh [--no-bootstrap] [--no-starship]
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Overridable pins ---------------------------------------------------------
# Set before lib.sh is sourced so lib.sh keeps any value from the environment.
NEOVIM_INSTALL_ROOT="${NEOVIM_INSTALL_ROOT:-$HOME/.local/opt}"

# shellcheck source=lib.sh
source "$DOTFILES_DIR/lib.sh"

# The complete apt footprint of this installer.
SYSTEM_PACKAGES=(
  eza
  zoxide
  fd-find
  fzf
  tree
  bat
  git
  gcc
  curl
  unzip
  ripgrep
  fontconfig
  xz-utils
)

# Mason package names; MASON_BINS holds the executable each one provides
# (the tree-sitter-cli package installs a binary named `tree-sitter`).
MASON_TOOLS=(
  stylua
  shfmt
  lua-language-server
  shellcheck
  marksman
  lemminx
  tree-sitter-cli
)
MASON_BINS=(
  stylua
  shfmt
  lua-language-server
  shellcheck
  marksman
  lemminx
  tree-sitter
)

# LazyVim's default parser list plus `sql`: the minimum this installer
# verifies. The shared config also requests `c_sharp`, so a full bootstrap
# compiles one parser more than this list.
TREE_SITTER_PARSERS=(
  bash
  c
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

BOOTSTRAP_TIMEOUT_MS="${BOOTSTRAP_TIMEOUT_MS:-900000}"

main() {
  local bootstrap=1 starship=1

  while (($#)); do
    case "$1" in
    --no-bootstrap) bootstrap=0 ;;
    --no-starship) starship=0 ;;
    *)
      printf 'Error: unknown argument: %s\n' "$1" >&2
      printf 'Usage: %s [--no-bootstrap] [--no-starship]\n' "${0##*/}" >&2
      exit 1
      ;;
    esac
    shift
  done

  if ! CPU_ARCHITECTURE="$(cpu_architecture)"; then
    exit 1
  fi

  install_system_packages
  install_user_nvim
  install_nerd_font
  if ((starship)); then
    install_starship
  else
    echo "skip:   starship disabled; shells are left untouched"
  fi
  link_nvim_config
  if ((starship)); then
    link_starship_config
  fi

  if ((bootstrap)); then
    bootstrap_editor
  else
    echo "skip:   bootstrap disabled; the first interactive nvim launch will install plugins"
  fi

  ADDONS="${HOME}/dotfiles/bash-zsh-addons.sh"

  if [[ -f "$ADDONS" ]]; then
    if [[ -n "$BASH_VERSION" ]]; then
      RC_FILE="${HOME}/.bashrc"
    elif [[ -n "$ZSH_VERSION" ]]; then
      RC_FILE="${HOME}/.zshrc"
    fi

    cat "$ADDONS" >>"$RC_FILE"
  else
    echo "Warning: $ADDONS not found, skipping addons." >&2
  fi

  report
}

# Echo the packages from SYSTEM_PACKAGES that dpkg does not report as installed.
missing_system_packages() {
  local pkg

  for pkg in "${SYSTEM_PACKAGES[@]}"; do
    dpkg-query -W -f='${db:Status-Abbrev}' "$pkg" 2>/dev/null | grep -q '^ii' ||
      printf '%s\n' "$pkg"
  done
}

install_system_packages() {
  local -a missing

  mapfile -t missing < <(missing_system_packages)

  if ((${#missing[@]} == 0)); then
    echo "ok:     system packages already installed: ${SYSTEM_PACKAGES[*]}"
    return 0
  fi

  # sudo is requested only when there is something left to install.
  prepare_sudo
  install_apt_packages "${missing[@]}"
}

# Path of the Neovim this installer manages, falling back to one already on
# PATH. Fails when neither exists.
nvim_path() {
  local architecture="${CPU_ARCHITECTURE:?CPU_ARCHITECTURE is not set}"
  local managed="$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}/bin/nvim"

  if [[ -x "$managed" ]]; then
    printf '%s\n' "$managed"
    return 0
  fi

  if command -v nvim >/dev/null 2>&1; then
    command -v nvim
    return 0
  fi

  return 1
}

install_user_nvim() {
  local nvim_bin
  local managed="$NEOVIM_INSTALL_ROOT/nvim-linux-${CPU_ARCHITECTURE}/bin/nvim"

  if nvim_bin="$(nvim_path)"; then
    echo "ok:     nvim already installed ($nvim_bin)"
  else
    mkdir -p "$NEOVIM_INSTALL_ROOT"
    # Extract as the invoking user so the tree stays user-owned even when sudo
    # was captured for the apt step.
    (
      SUDO=()
      install_nvim
    )

    if [[ ! -x "$managed" ]]; then
      printf 'Error: nvim did not install to %s\n' "$managed" >&2
      return 1
    fi
  fi

  # ~/.local/bin is on PATH for login shells on Ubuntu; link() never overwrites
  # an existing path.
  link "$managed" "$HOME/.local/bin/nvim"
}

link_nvim_config() {
  link "$DOTFILES_DIR/.config/nvim" "$HOME/.config/nvim"
}

# Starship is a shell prompt: it serves the terminal, not the editor, so this
# installer adds it without adding a language runtime for it. The binary comes
# from the official release tarball into ~/.local/bin because the distro
# package is 1.22.1 (upstream 1.27.0) and depends on three icon-font packages
# that a Nerd Font already covers.
#
# A failure here is a warning, not an abort: Neovim is the product, and a
# machine without network still gets a working editor.
install_starship() {
  local setup="$DOTFILES_DIR/setup-starship-ubuntu.sh"

  if [[ ! -f "$setup" ]]; then
    printf 'Warning: starship setup script missing: %s\n' "$setup" >&2
    return 0
  fi

  if ! bash "$setup"; then
    printf 'Warning: starship was not set up; Neovim is unaffected.\n' >&2
  fi
}

link_starship_config() {
  link "$DOTFILES_DIR/.config/starship.toml" "$HOME/.config/starship.toml"
}

# Comma-separated single-quoted Lua list for the given arguments:
#   lua_list a b c  ->  'a','b','c'
lua_list() {
  local item out=""

  for item in "$@"; do
    out="${out}'${item}',"
  done

  printf '%s\n' "${out%,}"
}

# Number of the parsers listed in TREE_SITTER_PARSERS present on disk.
count_parsers() {
  local parser count=0

  for parser in "${TREE_SITTER_PARSERS[@]}"; do
    [[ -f "$HOME/.local/share/nvim/site/parser/${parser}.so" ]] && count=$((count + 1))
  done

  printf '%s\n' "$count"
}

# Number of the binaries listed in MASON_BINS present in Mason's bin directory.
count_mason_tools() {
  local bin count=0

  for bin in "${MASON_BINS[@]}"; do
    [[ -x "$HOME/.local/share/nvim/mason/bin/${bin}" ]] && count=$((count + 1))
  done

  printf '%s\n' "$count"
}

bootstrap_editor() {
  local nvim_bin bins parsers mason_bin

  if ! nvim_bin="$(nvim_path)"; then
    printf 'Error: nvim is not available; cannot bootstrap the plugin set.\n' >&2
    return 1
  fi

  bins="$(lua_list "${MASON_BINS[@]}")"
  parsers="$(lua_list "${TREE_SITTER_PARSERS[@]}")"
  mason_bin="$HOME/.local/share/nvim/mason/bin"

  echo "bootstrap: syncing LazyVim plugins, ${#TREE_SITTER_PARSERS[@]} parsers and ${#MASON_TOOLS[@]} Mason tools"
  echo "           (first run downloads everything; this takes a few minutes)"

  # One headless session on purpose. `Lazy! sync` installs the plugin set and
  # runs each plugin's build hook, which is what compiles the tree-sitter
  # parsers. `Lazy load mason.nvim` is required before :MasonInstall exists.
  # Mason installs asynchronously, so the trailing wait keeps nvim alive until
  # every binary and parser is on disk.
  run_quietly "$nvim_bin" --headless \
    "+Lazy! sync" \
    "+Lazy load mason.nvim" \
    "+MasonInstall ${MASON_TOOLS[*]}" \
    "+lua vim.wait($BOOTSTRAP_TIMEOUT_MS, function() for _, b in ipairs({$bins}) do if vim.fn.executable('$mason_bin' .. '/' .. b) == 0 then return false end end for _, p in ipairs({$parsers}) do if vim.fn.filereadable(vim.fn.stdpath('data') .. '/site/parser/' .. p .. '.so') == 0 then return false end end return true end, 2000)" \
    +qa

  echo "bootstrap: done"
}

report() {
  local nvim_bin parsers tools starship_bin="$HOME/.local/bin/starship"

  if ! nvim_bin="$(nvim_path)"; then
    printf 'Error: nvim is not available.\n' >&2
    return 1
  fi

  parsers="$(count_parsers)"
  tools="$(count_mason_tools)"

  echo
  echo "Installed:"
  echo "  nvim:    $("$nvim_bin" --version | head -1)"
  echo "  path:    $nvim_bin"
  echo "  parsers: $parsers/${#TREE_SITTER_PARSERS[@]} tree-sitter parsers"
  echo "  mason:   $tools/${#MASON_BINS[@]} prebuilt tools in ~/.local/share/nvim/mason/bin"
  if [[ -x "$starship_bin" ]]; then
    echo "  starship: $("$starship_bin" --version | head -1) ($starship_bin)"
  else
    echo "  starship: not installed"
  fi
  echo
  echo "Open neovim with: ${nvim_bin}"
  echo "$HOME/.local/bin/nvim is linked to it for login shells."

  if ((parsers < ${#TREE_SITTER_PARSERS[@]})); then
    printf 'Warning: expected %s tree-sitter parsers, found %s.\n' \
      "${#TREE_SITTER_PARSERS[@]}" "$parsers" >&2
    printf '         Re-run the installer, or run :TSUpdate inside neovim.\n' >&2
  fi

  if ((tools < ${#MASON_BINS[@]})); then
    printf 'Warning: expected %s Mason tools, found %s.\n' \
      "${#MASON_BINS[@]}" "$tools" >&2
    printf '         Re-run the installer, or run :Mason inside neovim.\n' >&2
  fi
}

# Only run when executed directly (not when sourced, e.g. by tests).
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
