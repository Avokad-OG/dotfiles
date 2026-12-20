# shellcheck shell=bash disable=SC2034
# The .NET SDK and the C# tools used with Neovim.
#
# The SDK is a 229 MB download, so it stays in a block of its own: a machine
# that edits no C# should not pay for it. The editor-facing tools are guarded on
# Neovim actually being present.

dotnet_path() {
  local rc_file="${1:-$(rc_default)}" root dir

  # The snippet runs in future shells, so keep a leading $HOME literal rather
  # than baking this machine's absolute home path into the rc file.
  root="${DOTNET_DIR/#"$HOME"/\$HOME}"
  append_rc_text dotnet "$rc_file" <<EOF
export DOTNET_ROOT="$root"
export PATH="\$PATH:$root"
export PATH="\$PATH:$root/tools"
EOF

  # Also prepare this installer process for the editor bootstrap hook, which
  # runs after all block steps in the same shell.
  if [[ -x "$DOTNET_DIR/dotnet" ]]; then
    export DOTNET_ROOT="$DOTNET_DIR"
  fi
  for dir in "$DOTNET_DIR" "$DOTNET_DIR/tools"; do
    [[ -d "$dir" ]] && PATH="$dir:$PATH"
  done
  export PATH
}

feature_dotnet_steps=(
  install_dotnet
  install_csharpier
  install_roslyn
  dotnet_path
)

# Whether Neovim is actually present, not merely selected by the manifest.
# The Debian block links its managed binary into ~/.local/bin, which is not on
# PATH during the steps, so check the managed paths as well as the command.
neovim_installed() {
  local managed

  command -v nvim >/dev/null 2>&1 && return 0
  [[ -x "$HOME/.local/bin/nvim" ]] && return 0
  if [[ -n "${CPU_ARCHITECTURE:-}" ]]; then
    managed="${NEOVIM_INSTALL_ROOT:-$HOME/.local/opt}/nvim-linux-${CPU_ARCHITECTURE}/bin/nvim"
    [[ -x "$managed" ]] && return 0
  fi
  return 1
}

# --- steps --------------------------------------------------------------------

# The two tools are NuGet .NET tools installed under ~/.local/bin with the SDK
# directly. Mason's tool path for a NuGet tool proved unreliable, and the SDK is
# the single owner here. Each tool has its own version probe: Roslyn requires a
# transport flag even for --version.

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

# Print the version a .NET tool reports through its probe, stripping the build
# hash Roslyn appends (5.13.0-1.26514.10+d82b...). Extra arguments are the probe.
dotnet_tool_version() {
  local binary="$1"
  shift
  [[ -x "$binary" ]] || return 1
  DOTNET_ROOT="$DOTNET_DIR" "$binary" "$@" 2>/dev/null |
    awk 'NF { print; exit }' |
    sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/+.*//'
}

# Ensure one pinned .NET tool is installed at the requested version. An existing
# binary from a different pin is updated, so changing a version in lib.sh takes
# effect on the next installer run.
install_dotnet_tool() {
  local package="$1" version="$2" binary="$3" label="$4"
  shift 4
  local dotnet="$DOTNET_DIR/dotnet"
  local path="$HOME/.local/bin/$binary"
  local installed
  local -a probe=("$@")

  if [[ ! -x $dotnet ]]; then
    log_error "$label: the .NET SDK is not at $DOTNET_DIR"
    return 1
  fi

  installed="$(dotnet_tool_version "$path" "${probe[@]}" || true)"
  if [[ -n "$installed" && "$installed" == "$version" ]]; then
    log_ok "$label already installed (v$installed at $path)"
    return 0
  fi

  if [[ -n "$installed" ]]; then
    log_info "$label: updating v$installed -> $version in $HOME/.local/bin"
  else
    log_info "$label: installing $version into $HOME/.local/bin"
  fi

  mkdir -p "$HOME/.local/bin"
  if ! "$dotnet" tool update --allow-downgrade --tool-path "$HOME/.local/bin" \
    --version "$version" "$package" >/dev/null 2>&1; then
    # A formatting/LSP tool is not worth failing the whole install over; the
    # usual cause is the host runtime or NuGet access, not this script.
    log_warn "$label: not installed"
    log_warn "$label: to see why, run: $dotnet tool update --allow-downgrade --tool-path $HOME/.local/bin --version $version $package"
    return 0
  fi

  installed="$(dotnet_tool_version "$path" "${probe[@]}" || true)"
  if [[ -z "$installed" || "$installed" != "$version" ]]; then
    log_warn "$label: installed but did not start or report $version (got: ${installed:-none})"
    return 0
  fi

  log_ok "$label installed (v$installed at $path)"
}

install_csharpier() {
  if ! neovim_installed; then
    log_skip "csharpier: skipped (neovim is not installed)"
    return 0
  fi
  install_dotnet_tool csharpier "$CSHARPIER_VERSION" csharpier csharpier --version
}

install_roslyn() {
  if ! neovim_installed; then
    log_skip "roslyn-language-server: skipped (neovim is not installed)"
    return 0
  fi
  install_dotnet_tool roslyn-language-server "$ROSLYN_LS_VERSION" \
    roslyn-language-server roslyn-language-server --stdio --version
}
