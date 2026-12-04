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

Options:

- `--check` — validate the manifest and print the resolved footprint. Touches
  nothing, needs no `sudo`.
- `--no-bootstrap` — install everything except the editor's plugins, parsers and
  Mason tools. The first interactive `nvim` launch then does that work itself.

The run is **idempotent**: re-running reports what is already in place and never
overwrites a path it did not create. It writes nothing to `/etc`, and asks for
`sudo` only when an apt package is actually missing.

## What the profile installs

Nine blocks, in execution order: `neovim`, `eza`, `zoxide`, `fd-find`, `fzf`,
`tree`, `bat`, `font`, `starship`.

**apt** (19 packages) — `git` for lazy.nvim's partial clones, `gcc` to compile
parsers, `curl` and `unzip` for Mason downloads, `ripgrep` for live grep, the
Node and Lua runtimes the editor's tooling is built with (`nodejs`, `npm`,
`luarocks`, `lua5.4`, `liblua5.4-dev`), `python3-venv` for Mason's Python tools,
the six shell tools, `fontconfig` and `xz-utils` for the font.

**Mason** (17 tools) and **tree-sitter** (25 parsers) — installed by one headless
session after every other step, so the first interactive launch has nothing to
download.

**Links** (5) — `~/.config/nvim`, `~/.config/starship.toml`,
`~/.config/eza/theme.yml`, `~/.markdownlint-cli2.jsonc`, `~/.prettierrc.json`.

**Files outside the repo** — the latest Neovim release from the official tarball in
`~/.local/opt/nvim-linux-<arch>`, symlinked to `~/.local/bin/nvim`; the Meslo LGM
Nerd Font; Starship 1.27.0 from its release tarball in `~/.local/bin`; the four
Catppuccin bat themes in bat's own config directory.

**Shell rc** — one marked region per block in `~/.bashrc`: the LuaRocks PATH, the
Starship init, and the aliases each shell tool owns. Every alias group is guarded
with `command -v`, so a tool that is missing simply does not alias anything.

## Why this is not "minimal"

The name is historical. The profile installs a complete editor: Node, Lua and
Python are present because the editor's own tooling needs them. What it leaves
out is the `.NET` SDK — 229 MB — and with it the C# path: `csharpier` and
`roslyn_ls` stay off because the config only wires a tool when its runtime is on
`PATH`.

## Bootstrap

After the blocks are installed, the runner calls the editor's bootstrap once: a
single headless session that runs `Lazy! sync`, loads `mason.nvim`, calls
`MasonInstall` with the profile's tool list, and waits until every binary and
parser file exists.

- **Parsers are the promise.** If any of the 25 is missing, the run fails with
  exit 1 and names the missing parsers.
- **Mason tools are best effort.** A missing binary is reported as a warning with
  the `:MasonInstall` line to fix it, because a tool can fail for reasons outside
  the installer.

## Verify

```bash
~/.local/bin/nvim --version                      # NVIM v0.12.x (upstream latest)
ls ~/.local/share/nvim/site/parser/*.so | wc -l  # 25 or more
ls ~/.local/share/nvim/mason/bin | wc -l         # 18
~/.local/bin/starship --version                  # starship 1.27.0
~/.local/bin/nvim --headless +qa                 # silent
```

Inside Neovim: `:checkhealth`, `:Mason`, `:TSInstall`. A second run of the
installer should print `… already …` for every step and download nothing.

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

- `--profile regular` (default) → `PROFILE_REGULAR`: adds `.NET`, C# tooling, tmux
  with TPM, git tooling and the WezTerm config.
- `--profile vm` → `PROFILE_VM`: the same editor and shell tooling, no `.NET`.

Adding or removing a tool means editing `manifest.sh` — never these scripts. The
contract for a block is in [`features/BLUEPRINT.md`](../features/BLUEPRINT.md).
