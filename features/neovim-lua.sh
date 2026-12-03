# shellcheck shell=bash disable=SC2034
# LuaRocks and the Lua headers, present only to build `luacheck`.
#
# luacheck is not installed through Mason — Mason's Lua build is incompatible
# with Lua 5.5 — so this block carries the package manager and the interpreter
# its compiler needs, and installs the linter in a step.

feature_neovim_lua_requires=(neovim)

feature_neovim_lua_apt=(
  luarocks
  lua5.4
  liblua5.4-dev
)

feature_neovim_lua_mason=()

feature_neovim_lua_parsers=()

feature_neovim_lua_links=()

feature_neovim_lua_steps=(
  neovim_lua_install
)

neovim_lua_install() {
  install_luacheck
}
