# Ubuntu / Debian setup

`install-debian.sh` covers the whole apt-based family — Ubuntu, Debian and Raspberry
Pi OS — written against a headless server reached over SSH and tmux. What a profile
installs and every installer flag are in the [README](../README.md); this page is
what is specific to this family.

## Quick start

```bash
git clone <repo-url> ~/dotfiles
~/dotfiles/install.sh --profile regular --check   # resolve the footprint, install nothing
~/dotfiles/install.sh                             # asks the profile, then installs
```

`install.sh` and the installer it calls are **idempotent**: packages already present
are skipped, an existing symlink to the repo is reported and left alone, and a path
that is not ours is never overwritten.

## What is specific to apt

The package phase is one `apt-get update` plus one `apt-get install` for the packages
that are actually missing, so `sudo` is requested only when something has to be
installed. Package names live in the blocks, next to their Homebrew equivalents;
`--check` prints the resolved list for a profile before anything runs.

Traps that show up as symptoms rather than messages, each one a package the profile
is responsible for having installed:

- **A PyPI-hosted editor tool installs, then does nothing.** Those install into a
  virtualenv, and `ensurepip` is not in base `python3` on Debian's packaging — without
  the venv support package the install fails quietly and the file type has no tool.
- **A tool whose release is a `.zip` fails during the bootstrap.** The archiver is
  needed before the editor runs, so the profile installs it up front rather than
  discovering it mid-run.
- **`git diff` errors while the rest of git works.** The tracked git config names a
  pager binary; if the profile did not install it, every diff fails.
- **A Lua build fails looking for the interpreter.** Development headers provide the
  library and the `.so` but not the `lua<version>` binary, and the build tool then
  fails with an error about the interpreter, not about the headers.

All of them appear in `--check`'s resolved list. Nothing here writes to `/etc`, and
`sudo` is used for packages only.

## Prompt

The login shell stays bash, so the prompt is **Starship**, with its init line
appended to `~/.bashrc`. The style is the tracked `.config/starship.toml`, symlinked
into `~/.config/starship.toml` — edit the repo file and commit. To start from a preset
instead:

```bash
cd ~/dotfiles
starship preset pastel-powerline -o .config/starship.toml
# open a new shell; commit the change to keep it
```

Import the prompt icons client-side too — see the Nerd Font note in [Usage](usage.md).

## PATH in `~/.bashrc`

The installer appends marked regions for the .NET SDK (`~/.dotnet` and
`~/.dotnet/tools`, so `dotnet` resolves and global `dotnet tool` installs land on
`PATH`) and for `luacheck` (`~/.luarocks/bin`). Each region is updated in place on a
later run. Neovim needs no PATH entry: `~/.local/bin/nvim` is already there.

These apply to interactive shells only, so scripts and non-interactive SSH sessions do
not see them. If you need the tools there, put the same line in `~/.profile`:

```bash
export PATH="$HOME/.dotnet:$HOME/.dotnet/tools:$HOME/.luarocks/bin:$PATH"
```

## Verification

```bash
nvim --version                              # the release under ~/.local/opt, not a distro nvim
TERM=xterm-256color nvim +qa                # no startup errors
nvim --headless "+checkhealth vim.pack" +qa # no failed plugins
find ~/.local/share/nvim/site/pack/core/opt -mindepth 1 -maxdepth 1 -type d | wc -l
                                            # plugin count installed by vim.pack
tmux new -d                                 # tmux.conf loads cleanly (profiles with tmux)
```

The installer boots Neovim once at the end, so a silent first launch is the expected
result. With `--no-bootstrap` that work happens on your first interactive launch
instead, and `:Mason` / `:checkhealth vim.pack` show it finishing.

## After the first install

tmux still needs one `prefix + I` to install the TPM plugins. The rest — reloads, the
git config and its untracked `config.local` — is shared and documented in
[Usage](usage.md).
