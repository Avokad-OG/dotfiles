# shellcheck shell=bash disable=SC2034
# The .NET SDK, present only for Roslyn and csharpier.
#
# This is the one runtime kept in a block of its own: the SDK is a 229 MB
# download, so a machine that edits no C# should not pay for it even though it
# installs the rest of the editor's tooling.

feature_neovim_dotnet_requires=(neovim)

feature_neovim_dotnet_apt=()

feature_neovim_dotnet_mason=(
  csharpier
)

feature_neovim_dotnet_parsers=()

feature_neovim_dotnet_links=()

feature_neovim_dotnet_rc=(
  "shell/dotnet.bash|$HOME/.bashrc"
)

feature_neovim_dotnet_steps=(
  install_dotnet
)

# --- steps --------------------------------------------------------------------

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
