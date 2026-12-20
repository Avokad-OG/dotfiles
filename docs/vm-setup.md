# Virtual Machine Setup (`--profile vm`)

The profile for a virtual machine: the same editor and terminal tooling as the
regular Ubuntu profile, installed per user, **without the .NET SDK**.

Everything it installs is declared in `manifest.sh`, in the blocks listed under
`PROFILE_VM`. The script itself only parses flags and runs that profile, so this
page describes the profile, not a second implementation.

`install.sh` asks which profile to install on Ubuntu/Debian, so this one is
either chosen at the prompt or requested with `--profile vm`.

## Quick start

```bash
git clone <repo-url> ~/dotfiles
~/dotfiles/install-debian.sh --profile vm
```

Flags — `--check`, `--no-bootstrap`, `--profile` — are documented in the
[README](../README.md). The run is **idempotent**: re-running reports what is already in place and never
overwrites a path it did not create. It writes nothing to `/etc`, and asks for
`sudo` only when an apt package is actually missing.

## What it leaves out

The .NET SDK and the C# path that depends on it, tmux, and the WezTerm config: none of
those belong on a VM that is a server. Everything else the repo manages is in the
profile — `--check` prints the exact contents rather than this page.

## Where it puts things

Nothing outside the repo is written except under `$HOME`:

- the editor's own release under `~/.local/opt`, with a symlink into `~/.local/bin`;
- its plugins, parsers and tool binaries under `~/.local/share`;
- one marked region per block in `~/.bashrc` for the paths, the prompt init and the
  aliases that block owns, plus the `gh()` wrapper that keeps credentials out of the
  tracked git config.

Every alias group is guarded with `command -v`, so a tool that is not installed simply
does not alias anything. The marked regions are what the removal steps below delete.

## Why this is not "minimal"

The name is historical. It is a complete editor: the runtimes the editor's own
tooling builds against are part of the profile for that reason. What it leaves out is
the .NET SDK, and with it the C# path — the formatter and the C# language server are
not installed, and the config only loads `roslyn.nvim` when
`roslyn-language-server` is on `PATH`.

## Bootstrap

After the blocks are installed, the runner calls the editor's bootstrap once: a
single headless session that loads the config, lets `vim.pack.add` install missing
plugins, starts `mason-tool-installer` with the profile's tool list, triggers
`nvim-treesitter` once `tree-sitter` is present, and waits until every binary and
parser file exists.

- **Parsers are the promise.** If any parser the profile declares is missing, the run
  fails with exit 1 and names it.
- **Mason tools are best effort.** A missing binary is reported as a warning with
  the `:MasonInstall` line to fix it, because a tool can fail for reasons outside
  the installer.

## Verify

```bash
~/.local/bin/nvim --version                      # the release NEOVIM_VERSION resolved to
ls ~/.local/share/nvim/site/parser/*.so | wc -l  # the parsers count --check printed
ls ~/.local/share/nvim/mason/bin | wc -l         # the mason count --check printed
~/.local/bin/starship --version                  # prints its own version
~/.local/bin/nvim --headless +qa                 # silent
```

Compare the two `wc -l` lines against the `totals:` line `--check` printed for this
profile, not against this document.

Inside Neovim: `:checkhealth`, `:checkhealth vim.pack`, `:Mason`, `:TSInstall`. A
second run of the installer should print `… already …` for every step and download
nothing.

## Removing it

```bash
rm -rf ~/.local/opt/nvim-linux-* ~/.local/bin/nvim ~/.local/bin/starship
rm -rf ~/.local/share/nvim ~/.config/eza
rm -f  ~/.config/nvim ~/.config/starship.toml ~/.markdownlint-cli2.jsonc ~/.prettierrc.json
```

Then delete the marked `# >>> dotfiles: … >>>` regions from `~/.bashrc`. The apt
packages are shared with the rest of the system and are left alone.

## Relationship to the regular profile

There is one Debian-family entry point, `install-debian.sh`, and the profile is a
flag rather than a second script:

- `--profile regular` (default) → adds the .NET SDK with C# tooling, tmux with TPM,
  and the WezTerm config.
- `--profile vm` → the same editor, shell and git tooling without those three.

Adding or removing a tool means editing `manifest.sh` — never these scripts. The
contract for a block is in [`features/BLUEPRINT.md`](../features/BLUEPRINT.md).
