# shellcheck shell=bash disable=SC2034
# Python's venv support, present only for the `xmlformatter` Mason package.
#
# Mason builds pypi packages into a virtualenv, which needs `ensurepip` — the
# part the distro ships in python3-venv, not in base python3.

feature_neovim_python_requires=(neovim)

feature_neovim_python_apt=(
  python3-venv
)

feature_neovim_python_mason=(
  xmlformatter
)

feature_neovim_python_parsers=()

feature_neovim_python_links=()

feature_neovim_python_steps=()
