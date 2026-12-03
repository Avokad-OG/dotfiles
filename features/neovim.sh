# shellcheck shell=bash disable=SC2034
# The editor and everything that exists only to serve it: the binary, its config
# link, every parser, the Mason tools, and the runtimes the editor's tooling is
# built with (Node for the npm-built tools, LuaRocks for luacheck, Python's venv
# for xmlformatter).
#
# The runtimes live here rather than in blocks of their own because nothing
# outside Neovim uses them, and because everything they build must be installed
# before the first launch rather than on it.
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
  nodejs
  npm
  luarocks
  lua5.4
  liblua5.4-dev
  python3-venv
)

feature_neovim_mason=(
  # Prebuilt binaries: no runtime needed.
  stylua
  shfmt
  lua-language-server
  shellcheck
  marksman
  lemminx
  # The parser compiler.
  tree-sitter-cli=tree-sitter
  # Built with npm.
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
  # Built into a Python virtualenv.
  xmlformatter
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
  install_luacheck
)

# --- steps --------------------------------------------------------------------

# Path of the managed Neovim. A copy that merely happens to be on PATH is not
# this installer's business: it would shadow the pin without anyone noticing.
nvim_bin() {
  local architecture="${CPU_ARCHITECTURE:?CPU_ARCHITECTURE is not set}"

  if [[ -x "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}/bin/nvim" ]]; then
    printf '%s\n' "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}/bin/nvim"
  else
    return 1
  fi
}

nvim_present() {
  nvim_bin >/dev/null 2>&1
}

install_nvim() {
  local tmp_file
  local architecture="${CPU_ARCHITECTURE:?CPU_ARCHITECTURE is not set}"

  if nvim_present; then
    echo "ok:     nvim already installed ($(nvim_bin))"
    return 0
  fi

  echo "nvim:   not installed, installing..."
  tmp_file="$(mktemp)"

  if ! run_quietly curl -fL \
    -o "$tmp_file" \
    "https://github.com/neovim/neovim/releases/download/v${NEOVIM_VERSION}/nvim-linux-${architecture}.tar.gz"; then
    rm -f "$tmp_file"
    return 1
  fi

  if ! run_quietly "${SUDO[@]}" rm -rf \
    "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}" ||
    ! run_quietly "${SUDO[@]}" tar -C "$NEOVIM_INSTALL_ROOT" -xzf "$tmp_file"; then
    rm -f "$tmp_file"
    return 1
  fi

  rm -f "$tmp_file"

  if ! nvim_present; then
    printf 'Error: neovim did not install.\n' >&2
    return 1
  fi

  echo "nvim:   installed ($(nvim_bin))"
}

# The regular profile owns a system-wide copy under /opt; the minimal profile
# keeps everything in $HOME and needs no sudo.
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
  local architecture="${CPU_ARCHITECTURE:-}"

  case "${PROFILE:-}" in
  regular) return 0 ;;
  minimal)
    [[ -n "$architecture" ]] || architecture="$(cpu_architecture)" || return 1
    link "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}/bin/nvim" \
      "$HOME/.local/bin/nvim"
    ;;
  *)
    printf 'Error: neovim_link_bin does not know profile: %s\n' "${PROFILE:-<unset>}" >&2
    return 1
    ;;
  esac
}

# luacheck is not installed through Mason — its Lua build is incompatible with
# Lua 5.5 — so it comes from LuaRocks, which needs the interpreter and headers
# declared above.
install_luacheck() {
  if [[ -x "$LUA_ROCKS_BIN/luacheck" ]]; then
    echo "ok:     luacheck already installed ($LUA_ROCKS_BIN/luacheck)"
    return 0
  fi

  if ! command -v luarocks >/dev/null 2>&1; then
    printf 'Error: luarocks is required to install luacheck.\n' >&2
    return 1
  fi

  echo "luacheck: not installed, installing for Lua ${LUA_VERSION}..."
  if ! luarocks --lua-version="$LUA_VERSION" --local install luacheck; then
    printf 'Error: luarocks failed to install luacheck for Lua %s.\n' \
      "$LUA_VERSION" >&2
    printf 'A missing %s interpreter or headers is the usual cause; on\n' \
      "Lua ${LUA_VERSION}" >&2
    printf 'Debian/Ubuntu install the lua%s and liblua%s-dev packages.\n' \
      "$LUA_VERSION" "$LUA_VERSION" >&2
    return 1
  fi

  if [[ ! -x "$LUA_ROCKS_BIN/luacheck" ]]; then
    printf 'Error: luacheck did not install to %s.\n' "$LUA_ROCKS_BIN" >&2
    return 1
  fi

  echo "luacheck: installed ($LUA_ROCKS_BIN/luacheck)"
}
