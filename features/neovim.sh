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

luarocks_path() {
  local rc_file="${1:-$HOME/.bashrc}"
  append_rc_text neovim "$rc_file" <<'EOF'
export PATH="$PATH:$HOME/.luarocks/bin"
EOF
}

feature_neovim_steps=(
  install_nvim
  link_nvim_bin
  install_luacheck
  luarocks_path
)

# --- steps --------------------------------------------------------------------

# The editor is installed per user under NEOVIM_INSTALL_ROOT: no root is needed
# and nothing is shared between users. Both profiles use the same root, so one
# install path and one symlink serve them.
#
# A copy that merely happens to be on PATH is not this installer's business: it
# would shadow the pin without anyone noticing.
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
    log_ok "nvim already installed ($(nvim_bin))"
    return 0
  fi

  log_info "nvim: downloading ${NEOVIM_VERSION} into $NEOVIM_INSTALL_ROOT"

  if ! run_quietly mkdir -p "$NEOVIM_INSTALL_ROOT"; then
    log_error "could not create $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  tmp_file="$(mktemp)"

  if ! run_quietly curl -fL \
    -o "$tmp_file" \
    "https://github.com/neovim/neovim/releases/download/v${NEOVIM_VERSION}/nvim-linux-${architecture}.tar.gz"; then
    rm -f "$tmp_file"
    log_error "could not download neovim ${NEOVIM_VERSION}"
    return 1
  fi

  if ! run_quietly "${SUDO[@]}" rm -rf \
    "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}" ||
    ! run_quietly "${SUDO[@]}" tar -C "$NEOVIM_INSTALL_ROOT" -xzf "$tmp_file"; then
    rm -f "$tmp_file"
    log_error "could not unpack neovim into $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  rm -f "$tmp_file"

  if ! nvim_present; then
    log_error "neovim did not install into $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  log_ok "nvim ${NEOVIM_VERSION} installed ($(nvim_bin))"
}

# ~/.local/bin is on PATH for login shells, so this one symlink is the entry
# point for the editor.
link_nvim_bin() {
  link "$(nvim_bin)" "$HOME/.local/bin/nvim" ||
    { log_error "could not link nvim into $HOME/.local/bin"; return 1; }
}

# luacheck is not installed through Mason — its Lua build is incompatible with
# Lua 5.5 — so it comes from LuaRocks, which needs the interpreter and headers
# declared above.
install_luacheck() {
  if [[ -x "$LUA_ROCKS_BIN/luacheck" ]]; then
    log_ok "luacheck already installed ($LUA_ROCKS_BIN/luacheck)"
    return 0
  fi

  if ! command -v luarocks >/dev/null 2>&1; then
    log_error "luarocks is required to install luacheck"
    return 1
  fi

  log_info "luacheck: not installed, building for Lua ${LUA_VERSION}"
  if ! luarocks --lua-version="$LUA_VERSION" --local install luacheck; then
    log_error "luarocks could not install luacheck for Lua ${LUA_VERSION}"
    log_error "the usual cause is a missing Lua ${LUA_VERSION} interpreter or headers: Debian/Ubuntu ship them in lua${LUA_VERSION} and liblua${LUA_VERSION}-dev"
    return 1
  fi

  if [[ ! -x "$LUA_ROCKS_BIN/luacheck" ]]; then
    log_error "luacheck did not install to $LUA_ROCKS_BIN"
    return 1
  fi

  log_ok "luacheck installed ($LUA_ROCKS_BIN/luacheck)"
}
