# shellcheck shell=bash disable=SC2034
# Feature manifest — the one place a profile's blocks are chosen.
#
# Data only: sourced by lib.sh, never executed.
#
# Each block name maps to features/<name>.sh. Inside that file the contribution
# arrays use the same name with hyphens turned into underscores:
#   block "neovim-dotnet"  ->  feature_neovim_dotnet_apt, _mason, ...
#
# Order is execution order and dependency order. A block may only require blocks
# that appear earlier in the same profile.
#
# Two Neovim blocks, on purpose. Everything the editor needs — binary, config,
# parsers, Mason tools, and the Node/Lua/Python runtimes its tooling is built
# with — is in `neovim`. `neovim-dotnet` is separate only because the .NET SDK
# is a 229 MB download that a machine editing no C# should not pay for.
#
# Profiles differ only by which blocks they list: `vm` is the editor, the shell tools
# and the git tooling; `regular` adds tmux, the WezTerm config and the .NET SDK; `pi`
# lists the same blocks as `vm` today, and exists so the dispatcher can name the
# machine it detected — a 229 MB SDK is not something an aarch64 board pays for.
#
# `macos` has its own list rather than reusing one: it adds the zsh plugin set and
# the graphical applications, and its prompt is Starship instead of Powerlevel10k.
# Blocks declare their Homebrew names beside their apt names, and the platform
# decides which set is installed.

PROFILE_NAMES=(regular vm pi macos)

# Which of those an entry point may offer. The dispatcher asks only about the family it
# detected, so a Debian host is never offered the macOS block list.
DEBIAN_PROFILES=(regular vm pi)
MACOS_PROFILES=(macos)

PROFILE_REGULAR=(
  neovim
  neovim-dotnet
  eza
  zoxide
  fd-find
  fzf
  tree
  bat
  font
  starship
  tmux
  git
  wezterm
)

PROFILE_VM=(
  neovim
  eza
  zoxide
  fd-find
  fzf
  tree
  bat
  font
  starship
  git
)

# Raspberry Pi OS: the workstation blocks without the .NET SDK.
PROFILE_PI=(
  neovim
  eza
  zoxide
  fd-find
  fzf
  tree
  bat
  font
  starship
  git
)

# macOS: the workstation blocks, Starship as the prompt, zsh plugins, the
# graphical applications — and no WezTerm, which this repo does not configure here.
PROFILE_MACOS=(
  neovim
  neovim-dotnet
  eza
  zoxide
  fd-find
  fzf
  tree
  bat
  font
  starship
  #tmux
  rex
  git
  zsh
  macos-apps
)
