#!/usr/bin/env bash
# Configuration every installer shares, and the list of the library's parts.
#
# This file holds no logic. It sets the fallback for each version a block pins, then
# sources one file per concern. The caller must set DOTFILES_DIR first.

SUDO=()
DOTNET_DIR="${DOTNET_DIR:-$HOME/.dotnet}"
# 10.0.404 is the first patch whose runtime (10.0.15) supports OpenSSL 4, which
# Ubuntu 26.10 ships. Earlier SDKs abort every HTTPS call on such a host with
# "No usable version of libssl was found".
DOTNET_VERSION="${DOTNET_VERSION:-10.0.404}"
LUA_VERSION="${LUA_VERSION:-5.4}"
LUA_ROCKS_BIN="${LUA_ROCKS_BIN:-$HOME/.luarocks/bin}"
# Minimum editor version: the config uses vim.pack/vim.lsp.enable built-ins and
# runs on 0.12.6 (Omarchy's package) as well as 0.13.
NEOVIM_MIN_VERSION="${NEOVIM_MIN_VERSION:-0.12}"
# "latest" follows the upstream release; set a version (0.12.5) to pin one. The
# install step compares what is on disk with the tag and only downloads when they
# differ, so "latest" also updates an existing install.
NEOVIM_VERSION="${NEOVIM_VERSION:-latest}"
NEOVIM_INSTALL_ROOT="${NEOVIM_INSTALL_ROOT:-$HOME/.local/opt}"
# "latest" follows the upstream release; set a version (0.2.48) to pin one.
SQLS_VERSION="${SQLS_VERSION:-latest}"
CSHARPIER_VERSION="${CSHARPIER_VERSION:-1.2.6}"
# roslyn.nvim requires Roslyn >= 5.12.0-1.26453.19; default is a tested NuGet release.
ROSLYN_LS_VERSION="${ROSLYN_LS_VERSION:-5.13.0-1.26514.10}"
NERD_FONT_URL="${NERD_FONT_URL:-https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.tar.xz}"
DOTNET_INSTALLER_URL="${DOTNET_INSTALLER_URL:-https://dot.net/v1/dotnet-install.sh}"
HOMEBREW_INSTALLER_URL="${HOMEBREW_INSTALLER_URL:-https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh}"
TPM_REPOSITORY="${TPM_REPOSITORY:-https://github.com/tmux-plugins/tpm}"
# Milliseconds the headless editor session may wait for parsers and tools.
# The bootstrap wait stops for either reason: a hard cap on the whole step, and a
# shorter window with no progress at all, so a download that will never finish is
# reported in minutes rather than burning the cap.
BOOTSTRAP_TIMEOUT_MS="${BOOTSTRAP_TIMEOUT_MS:-600000}"
BOOTSTRAP_STALL_MS="${BOOTSTRAP_STALL_MS:-180000}"
# Set by an installer's --no-bootstrap: the first interactive launch then does
# the plugin, parser and tool installation itself.
SKIP_BOOTSTRAP="${SKIP_BOOTSTRAP:-0}"

# The library, one concern per file. The order is reading order: every part only
# defines functions. The last one matters — runner.sh loads the block files, and they
# call into everything above it.
source "$DOTFILES_DIR/lib/log.sh"
source "$DOTFILES_DIR/lib/shell.sh"
source "$DOTFILES_DIR/lib/links.sh"
source "$DOTFILES_DIR/lib/packages.sh"
source "$DOTFILES_DIR/lib/manifest.sh"
source "$DOTFILES_DIR/lib/validate.sh"
source "$DOTFILES_DIR/lib/rc.sh"
source "$DOTFILES_DIR/lib/runner.sh"
