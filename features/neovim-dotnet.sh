# shellcheck shell=bash disable=SC2034
# The .NET SDK, present only for Roslyn and csharpier.
#
# The SDK is installed by the shared installer helper; this block owns it
# because nothing outside Neovim uses it. `csharpier` is built with
# `dotnet tool install`.

feature_neovim_dotnet_requires=(neovim)

feature_neovim_dotnet_apt=()

feature_neovim_dotnet_mason=(
  csharpier
)

feature_neovim_dotnet_parsers=()

feature_neovim_dotnet_links=()

feature_neovim_dotnet_steps=(
  neovim_dotnet_install
)

neovim_dotnet_install() {
  install_dotnet
}
