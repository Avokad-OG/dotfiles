# shellcheck shell=bash disable=SC2034
# The .NET SDK, present only for Roslyn and csharpier.
#
# This is the one runtime kept in a block of its own: the SDK is a 229 MB
# download, so a machine that edits no C# should not pay for it even though it
# installs the rest of the editor's tooling.

feature_neovim_dotnet_requires=(neovim)

dotnet_path() {
  local rc_file="${1:-$(rc_default)}"
  append_rc_text neovim-dotnet "$rc_file" <<'EOF'
export DOTNET_ROOT="$HOME/.dotnet"
export PATH="$PATH:$HOME/.dotnet"
export PATH="$PATH:$HOME/.dotnet/tools"
EOF
}

feature_neovim_dotnet_steps=(
  install_dotnet
  install_csharpier
  dotnet_path
)

# --- steps --------------------------------------------------------------------

# csharpier is a NuGet tool, and Mason's own path for one calls `dotnet tool
# update` and then waits for a binary that more than once never arrived: Mason
# treats an existing package directory as installed, so a half-finished attempt
# is never retried. The SDK is asked directly instead, and the shim lands in
# ~/.local/bin, which is where the formatter looks for it.

dotnet_sdk_installed() {
  [[ -x "$DOTNET_DIR/dotnet" ]] &&
    "$DOTNET_DIR/dotnet" --list-sdks 2>/dev/null |
    grep -Fq "${DOTNET_VERSION} ["
}

install_dotnet() {
  if dotnet_sdk_installed; then
    log_ok ".NET ${DOTNET_VERSION} SDK already installed ($DOTNET_DIR)"
    return 0
  fi

  log_info ".NET ${DOTNET_VERSION} SDK not found, installing from Microsoft"
  if ! curl -fsSL "$DOTNET_INSTALLER_URL" |
    /bin/bash -s -- \
      --install-dir "$DOTNET_DIR" \
      --version "$DOTNET_VERSION" \
      --no-path; then
    log_error ".NET SDK installation failed"
    return 1
  fi

  if ! dotnet_sdk_installed; then
    log_error ".NET SDK reported success but is not at $DOTNET_DIR"
    return 1
  fi

  log_ok ".NET ${DOTNET_VERSION} SDK installed ($DOTNET_DIR)"
}

install_csharpier() {
  local dotnet="$DOTNET_DIR/dotnet"

  if [[ -x "$HOME/.local/bin/csharpier" ]]; then
    log_ok "csharpier already installed ($HOME/.local/bin/csharpier)"
    return 0
  fi

  if [[ ! -x $dotnet ]]; then
    log_error "csharpier: the .NET SDK is not at $DOTNET_DIR"
    return 1
  fi

  log_info "csharpier: installing $CSHARPIER_VERSION into $HOME/.local/bin"
  mkdir -p "$HOME/.local/bin"
  if ! "$dotnet" tool update --tool-path "$HOME/.local/bin" \
    --version "$CSHARPIER_VERSION" csharpier >/dev/null 2>&1; then
    # A formatter is not worth failing a whole install over, and the reason is
    # usually the machine's OpenSSL rather than this script: .NET aborts with
    # "No usable version of libssl was found" when it cannot find 1.1 or 3.x.
    log_warn "csharpier: not installed (C# formatting will be unavailable)"
    log_warn "csharpier: to see why, run: $dotnet tool update --tool-path $HOME/.local/bin --version $CSHARPIER_VERSION csharpier"
    return 0
  fi

  # The shim is an apphost: it finds the runtime through DOTNET_ROOT, which this
  # block writes into ~/.bashrc. Verify it the way a shell will run it, and treat a
  # tool that installs but cannot start as a warning rather than a failure.
  if ! DOTNET_ROOT="$DOTNET_DIR" "$HOME/.local/bin/csharpier" --version >/dev/null 2>&1; then
    log_warn "csharpier: installed but does not start; check :ConformInfo in nvim"
    return 0
  fi

  log_ok "csharpier installed ($HOME/.local/bin/csharpier)"
}
