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

feature_neovim_brew=(
  neovim
  luacheck
  node
  tree-sitter-cli
  ripgrep
  python@3.14
)

feature_neovim_mason=(
  # Prebuilt binaries: no runtime needed.
  stylua
  shfmt
  lua-language-server
  shellcheck
  marksman
  lemminx
  # The parser compiler and the four tools whose binary is not named after them
  # — `tool=bin` is what the bootstrap waits for on disk.
  tree-sitter-cli=tree-sitter
  css-lsp=vscode-css-language-server
  html-lsp=vscode-html-language-server
  json-lsp=vscode-json-language-server
  xmlformatter=xmlformat
  # Built with npm.
  bash-language-server
  prettierd
  eslint_d
  htmlhint
  jsonlint
  markdownlint-cli2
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
  ".markdownlint-cli2.jsonc|$HOME/.markdownlint-cli2.jsonc"
  ".prettierrc.json|$HOME/.prettierrc.json"
)

luarocks_path() {
  # luacheck comes from Homebrew on macOS, so there is no LuaRocks tree to put on
  # PATH; writing the line anyway would be a promise the machine cannot keep.
  if is_macos; then
    log_skip "luacheck comes from Homebrew; no LuaRocks path to add"
    return 0
  fi

  local rc_file="${1:-$(rc_default)}"
  append_rc_text neovim "$rc_file" <<'EOF'
export PATH="$PATH:$HOME/.luarocks/bin"
EOF
}

# Hook the runner calls once, after every block's steps. Install the plugin set,
# the parsers and the Mason tools in one headless session so a first interactive
# launch has nothing to download; the lists are the manifest's, aggregated for
# the active profile, so both profiles run this code with different content.
#
# `Lazy! sync` installs plugins and runs their build hooks, which is what
# compiles the parsers. `Lazy load mason.nvim` is required before :MasonInstall
# exists. Mason installs asynchronously, so the wait keeps nvim alive until every
# binary and parser file is on disk.
editor_bootstrap() {
  local nvim_bin lua_file log_file line reported=0

  if ! nvim_bin="$(nvim_command)"; then
    log_error "nvim is not installed; nothing to bootstrap"
    return 1
  fi

  # The blocks write these directories into ~/.bashrc for future shells, but this
  # session is the one that has to find them: without the .NET SDK on PATH, Mason
  # cannot install csharpier (a NuGet tool), and LuaRocks backs luacheck. The
  # directories come from the same pins the blocks use, not from literals.
  local dir prefix
  for dir in "$HOME/.local/bin" "$DOTNET_DIR" "$DOTNET_DIR/tools" "$LUA_ROCKS_BIN"; do
    [[ -d $dir ]] && PATH="$dir:$PATH"
  done

  # Homebrew's bin directory is not on PATH for a non-login shell, and the tools
  # the bootstrap drives through Mason — node, python — live there. python@3.14 is
  # keg-only, so its libexec directory is the one that provides `python3`.
  if is_macos && prefix="$(brew_path 2>/dev/null)" && [[ -n "$prefix" ]]; then
    prefix="$(dirname "$(dirname "$prefix")")"
    [[ -d "$prefix/bin" ]] && PATH="$prefix/bin:$PATH"
    [[ -d "$prefix/opt/python@3.14/libexec/bin" ]] &&
      PATH="$prefix/opt/python@3.14/libexec/bin:$PATH"
  fi
  export PATH

  lua_file="$(mktemp "${TMPDIR:-/tmp}/bootstrap.XXXXXX")" || return 1
  log_file="$(mktemp "${TMPDIR:-/tmp}/bootstrap-log.XXXXXX")" || return 1
  write_bootstrap_script "$lua_file"

  log_info "bootstrap: plugins, ${#PROFILE_PARSERS[@]} parsers and ${#PROFILE_MASON[@]} Mason tools"
  log_info "bootstrap: the first run downloads everything; it gives up after $((BOOTSTRAP_TIMEOUT_MS / 60000))m, or $((BOOTSTRAP_STALL_MS / 1000))s without progress"

  local session_status=0
  "$nvim_bin" --headless \
    "+Lazy! sync" \
    "+Lazy load mason.nvim" \
    "+MasonInstall ${PROFILE_MASON[*]}" \
    "+luafile $lua_file" \
    +qa >"$log_file" 2>&1 || session_status=$?

  # The script's verdict is the truth, not the exit code: Mason aborts packages
  # still finalising when nvim quits, which nvim reports as an error even though
  # everything the wait promised is on disk.
  if ! grep -q 'bootstrap: wait complete' "$log_file"; then
    log_error "bootstrap: the headless session failed (exit $session_status)"
    # The script writes its own diagnosis; the rest is nvim's chatter, and Mason's
    # progress output has no trailing newline, so the verdict can start mid-line.
    while IFS= read -r line; do
      if [[ $line == *"bootstrap: "* ]]; then
        log_error "bootstrap: ${line##*bootstrap: }"
        reported=1
      fi
    done <"$log_file"
    ((reported)) || log_error "bootstrap: the wait never reached a verdict"
    log_error "bootstrap: open nvim and check :Lazy and :Mason, or re-run with --no-bootstrap to skip this step"
    log_error "bootstrap: full session output kept in $log_file"
    rm -f "$lua_file"
    return 1
  fi

  rm -f "$lua_file" "$log_file"
  bootstrap_verify
}

# The wait lives in a Lua file rather than an inline :lua one-liner: it has to
# notice that nothing is arriving, name what never arrived, and exit non-zero so
# a broken install fails instead of reporting success with a half-built editor.
#
# Progress is a new parser or binary, or a growing Mason log — one npm install can
# run for minutes without producing either, and that must not look like a stall.
write_bootstrap_script() {
  local dest="$1" bins parsers tools bin_list parser_list tool_list

  bin_list="$(printf "'%s', " "${PROFILE_MASON_BINS[@]}")"
  parser_list="$(printf "'%s', " "${PROFILE_PARSERS[@]}")"
  tool_list="$(printf "'%s', " "${PROFILE_MASON[@]}")"
  bins="${bin_list%, }"
  parsers="${parser_list%, }"
  tools="${tool_list%, }"

  cat >"$dest" <<LUA
local bins = { $bins }
local parsers = { $parsers }
local tools = { $tools }
local mason_bin = '$HOME/.local/share/nvim/mason/bin'
local parser_dir = vim.fn.stdpath('data') .. '/site/parser'
local timeout_ms = $BOOTSTRAP_TIMEOUT_MS
local stall_ms = $BOOTSTRAP_STALL_MS

local function present()
  local n = 0
  for _, b in ipairs(bins) do
    if vim.fn.executable(mason_bin .. '/' .. b) == 1 then n = n + 1 end
  end
  for _, p in ipairs(parsers) do
    if vim.fn.filereadable(parser_dir .. '/' .. p .. '.so') == 1 then n = n + 1 end
  end
  return n
end

local function log_bytes()
  local total = 0
  for _, f in ipairs(vim.fn.glob(vim.fn.stdpath('data') .. '/mason/logs/*/*.log', false, true)) do
    total = total + vim.fn.getfsize(f)
  end
  -- Plugins arrive before any parser or binary does, so cloning them has to count
  -- as progress; otherwise a slow network looks like a dead install.
  return total + vim.fn.len(vim.fn.glob(vim.fn.stdpath('data') .. '/lazy/*', false, true))
end

-- Mason writes the binary before it finalises the package, and aborts unfinished
-- installs when nvim exits; so a binary on disk is not yet a finished install.
local function mason_settled()
  local loaded, registry = pcall(require, 'mason-registry')
  if not loaded then return true end
  for _, tool in ipairs(tools) do
    local known, pkg = pcall(registry.get_package, tool)
    if known and not pkg:is_installed() then return false end
  end
  return true
end

local total = #bins + #parsers
local uv = vim.uv or vim.loop
local last_count, last_bytes = -1, -1
local last_progress = uv.now()
local stalled = false

vim.wait(timeout_ms, function()
  local count, bytes = present(), log_bytes()
  if count ~= last_count or bytes ~= last_bytes then
    last_count, last_bytes, last_progress = count, bytes, uv.now()
  elseif uv.now() - last_progress > stall_ms then
    stalled = true
    return true
  end
  return count == total and mason_settled()
end, 1000)

if present() == total and mason_settled() then
  io.stdout:write('\nbootstrap: wait complete\n')
  return
end

local missing = {}
for _, b in ipairs(bins) do
  if vim.fn.executable(mason_bin .. '/' .. b) == 0 then table.insert(missing, b) end
end
for _, p in ipairs(parsers) do
  if vim.fn.filereadable(parser_dir .. '/' .. p .. '.so') == 0 then table.insert(missing, p) end
end
local why = stalled and ('stalled for ' .. math.floor(stall_ms / 1000) .. 's')
  or ('timed out after ' .. math.floor(timeout_ms / 60000) .. 'm')
io.stdout:write(string.format('\nbootstrap: %s with %d of %d present; missing: %s\n',
  why, present(), total, table.concat(missing, ' ')))
vim.cmd('cq')
LUA
}

# Parsers are the install's promise, so a short parser count fails the run.
# A Mason binary can fail for reasons outside the installer (a network hiccup, a
# tool that builds from npm), so it is named and left as a warning.
bootstrap_verify() {
  local parser bin
  local -a missing_parsers=() missing_tools=()

  for parser in "${PROFILE_PARSERS[@]}"; do
    [[ -f "$HOME/.local/share/nvim/site/parser/$parser.so" ]] || missing_parsers+=("$parser")
  done
  for bin in "${PROFILE_MASON_BINS[@]}"; do
    [[ -x "$HOME/.local/share/nvim/mason/bin/$bin" ]] || missing_tools+=("$bin")
  done

  if ((${#missing_parsers[@]})); then
    log_error "bootstrap: ${#missing_parsers[@]} of ${#PROFILE_PARSERS[@]} parsers missing: ${missing_parsers[*]}"
    log_error "bootstrap: open nvim and run :TSInstall ${missing_parsers[*]}"
    return 1
  fi
  log_ok "bootstrap: ${#PROFILE_PARSERS[@]}/${#PROFILE_PARSERS[@]} parsers present"

  if ((${#missing_tools[@]})); then
    log_warn "bootstrap: ${#missing_tools[@]} of ${#PROFILE_MASON[@]} Mason tools missing: ${missing_tools[*]}"
    log_warn "bootstrap: open nvim and run :MasonInstall ${missing_tools[*]}"
    return 0
  fi
  log_ok "bootstrap: ${#PROFILE_MASON[@]}/${#PROFILE_MASON[@]} Mason binaries present"
}

feature_neovim_steps=(
  install_nvim
  link_nvim_bin
  install_sqls
  install_luacheck
  luarocks_path
)

# --- steps --------------------------------------------------------------------

# sqls is the SQL language server: one static Go binary from the official release
# into ~/.local/bin. Mason is not used because its sqls package compiles from
# source and needs the Go toolchain, which nothing else here wants on disk. Only
# x86_64 is published, so other architectures keep SQL highlighting without a
# language server.
sqls_asset() {
  case "${CPU_ARCHITECTURE:-}" in
  x86_64) printf 'sqls-linux-%s.zip\n' "$SQLS_VERSION" ;;
  *) return 1 ;;
  esac
}

install_sqls() {
  # Homebrew owns this on macOS, so the download would shadow a managed install.
  if is_macos; then
    log_skip "no sqls release for macOS; SQL highlighting stays, the server is skipped"
    return 0
  fi

  local asset tmp_dir

  if [[ -x "$HOME/.local/bin/sqls" ]]; then
    log_ok "sqls already installed ($HOME/.local/bin/sqls)"
    return 0
  fi

  # An unpublished architecture loses the language server, not the install.
  if ! asset="$(sqls_asset)"; then
    log_warn "sqls publishes no ${CPU_ARCHITECTURE:-unknown} build; skipping the SQL language server"
    return 0
  fi

  log_info "sqls: downloading $SQLS_VERSION into $HOME/.local/bin"
  tmp_dir="$(mktemp -d)"

  if ! run_quietly curl -fsSL \
    "https://github.com/sqls-server/sqls/releases/download/v${SQLS_VERSION}/${asset}" \
    -o "$tmp_dir/sqls.zip" ||
    ! run_quietly unzip -q "$tmp_dir/sqls.zip" -d "$tmp_dir"; then
    rm -rf "$tmp_dir"
    log_error "could not download or unpack $asset"
    return 1
  fi

  if ! run_quietly mkdir -p "$HOME/.local/bin" ||
    ! run_quietly mv "$tmp_dir/sqls" "$HOME/.local/bin/sqls"; then
    rm -rf "$tmp_dir"
    log_error "could not install sqls into $HOME/.local/bin"
    return 1
  fi

  chmod +x "$HOME/.local/bin/sqls"
  rm -rf "$tmp_dir"
  log_ok "sqls installed ($HOME/.local/bin/sqls)"
}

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

# The binary the bootstrap has to run. On the Debian family only the managed copy
# counts, so a distro nvim on PATH cannot shadow it; on macOS Homebrew owns the
# editor, so PATH is the only place it can be.
nvim_command() {
  # The architecture pin is an invariant of the Debian install, not of a PATH
  # lookup, so its absence must not abort the fallback below.
  if [[ -n "${CPU_ARCHITECTURE:-}" ]] && nvim_bin >/dev/null 2>&1; then
    nvim_bin
    return 0
  fi

  if is_macos && command -v nvim >/dev/null 2>&1; then
    command -v nvim
    return 0
  fi

  return 1
}

# The release URL has one form per mode: a pinned version names its tag, while
# "latest" uses the redirect GitHub serves for the newest stable release.
nvim_release_url() {
  local architecture="$1"

  if [[ "$NEOVIM_VERSION" == "latest" ]]; then
    printf 'https://github.com/neovim/neovim/releases/latest/download/nvim-linux-%s.tar.gz\n' \
      "$architecture"
  else
    printf 'https://github.com/neovim/neovim/releases/download/v%s/nvim-linux-%s.tar.gz\n' \
      "${NEOVIM_VERSION#v}" "$architecture"
  fi
}

# The tag the "latest" redirect lands on. Asking for the redirect costs one request
# and no JSON parser, and it fails quietly: a machine that cannot reach GitHub keeps
# the install it has instead of failing the whole run over a version check.
nvim_latest_tag() {
  local resolved

  resolved="$(curl -fsSLI -o /dev/null -w '%{url_effective}' \
    "https://github.com/neovim/neovim/releases/latest" 2>/dev/null)" || return 1

  case "$resolved" in
  */tag/*) printf '%s\n' "${resolved##*/tag/}" ;;
  *) return 1 ;;
  esac
}

# What the installed binary reports, e.g. "NVIM v0.12.5" -> v0.12.5.
nvim_installed_tag() {
  local first_line

  first_line="$(nvim_bin 2>/dev/null)" || return 1
  first_line="$("$first_line" --version 2>/dev/null | head -n 1)" || return 1
  printf '%s\n' "${first_line##* }"
}

install_nvim() {
  # Homebrew owns this on macOS, so the download would shadow a managed install.
  if is_macos; then
    log_skip "neovim comes from Homebrew on macOS"
    return 0
  fi

  local tmp_file staging
  local architecture="${CPU_ARCHITECTURE:?CPU_ARCHITECTURE is not set}"

  local wanted="$NEOVIM_VERSION"
  local installed=""

  if nvim_present; then
    installed="$(nvim_installed_tag || true)"

    if [[ "$NEOVIM_VERSION" != "latest" ]]; then
      log_ok "nvim already installed ($installed at $(nvim_bin))"
      if [[ -n "$installed" && "$installed" != "v${NEOVIM_VERSION#v}" ]]; then
        log_warn "the pin is v${NEOVIM_VERSION#v}; remove $(dirname "$(dirname "$(nvim_bin)")") to reinstall it"
      fi
      return 0
    fi

    if ! wanted="$(nvim_latest_tag)"; then
      log_warn "could not reach GitHub to check the latest Neovim; keeping $installed"
      return 0
    fi

    if [[ -n "$installed" && "$installed" == "$wanted" ]]; then
      log_ok "nvim is already at the latest release ($installed)"
      return 0
    fi

    log_info "nvim: updating $installed -> $wanted in $NEOVIM_INSTALL_ROOT"
  else
    log_info "nvim: downloading ${NEOVIM_VERSION} into $NEOVIM_INSTALL_ROOT"
  fi

  if ! run_quietly mkdir -p "$NEOVIM_INSTALL_ROOT"; then
    log_error "could not create $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  tmp_file="$(mktemp)"

  if ! run_quietly curl -fL \
    -o "$tmp_file" \
    "$(nvim_release_url "$architecture")"; then
    rm -f "$tmp_file"
    log_error "could not download neovim ${wanted}"
    return 1
  fi

  # Unpack beside the old install and only then replace it: a download that fails
  # half way through must not leave the machine without an editor.
  staging="$(mktemp -d)"
  if ! run_quietly tar -C "$staging" -xzf "$tmp_file"; then
    rm -f "$tmp_file"
    rm -rf "$staging"
    log_error "could not unpack neovim into $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  if ! run_quietly rm -rf "$NEOVIM_INSTALL_ROOT/nvim-linux-${architecture}" ||
    ! run_quietly mv "$staging/nvim-linux-${architecture}" "$NEOVIM_INSTALL_ROOT/"; then
    rm -f "$tmp_file"
    rm -rf "$staging"
    log_error "could not install neovim into $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  rm -f "$tmp_file"
  rm -rf "$staging"

  if ! nvim_present; then
    log_error "neovim did not install into $NEOVIM_INSTALL_ROOT"
    return 1
  fi

  log_ok "nvim ${wanted} installed ($(nvim_bin))"
}

# ~/.local/bin is on PATH for login shells, so this one symlink is the entry
# point for the editor.
link_nvim_bin() {
  # Homebrew's nvim is already on PATH; the managed binary this would link does
  # not exist on macOS, and an empty source must not fail the run.
  if is_macos; then
    log_skip "nvim comes from Homebrew; nothing to link into ~/.local/bin"
    return 0
  fi

  link "$(nvim_bin)" "$HOME/.local/bin/nvim" ||
    { log_error "could not link nvim into $HOME/.local/bin"; return 1; }
}

# luacheck is not installed through Mason — its Lua build is incompatible with
# Lua 5.5 — so it comes from LuaRocks, which needs the interpreter and headers
# declared above.
install_luacheck() {
  # Homebrew owns this on macOS, so the download would shadow a managed install.
  if is_macos; then
    log_skip "luacheck comes from Homebrew on macOS"
    return 0
  fi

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
