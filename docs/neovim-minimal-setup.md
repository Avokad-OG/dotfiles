# Neovim-only Setup (install-nvim-ubuntu.sh)

A standalone, **manually triggered** installer that sets up Neovim plus the
Starship prompt, and nothing else. `install.sh` never dispatches to it:
`install-ubuntu.sh` stays the default Ubuntu profile, and this one is run by
hand when the box only needs an editor.

It installs no Node, .NET, LuaRocks or Python toolchain. Every editor dependency
is either a prebuilt binary or shipped inside Neovim's own data directory;
Starship is the one piece outside it, and it is a static binary.

Both installers link the same `.config/nvim`. The shared config detects which
runtimes are present and only wires up the tools it can actually run — see
[How the config adapts](#how-the-config-adapts). Nothing about the
`install-ubuntu.sh` profile changes.

## Quick start

```bash
git clone <repo-url> ~/dotfiles
~/dotfiles/install-nvim-ubuntu.sh
```

The installer is **idempotent**: re-running it reports `ok:` for everything
already in place and never overwrites a path it did not create.

Options:

- `--no-bootstrap` — install the editor and the config only. The first
  interactive `nvim` launch then installs plugins, parsers and Mason tools
  itself.
- `--no-starship` — skip the prompt entirely: no binary, no
  `~/.config/starship.toml` link, and `~/.bashrc` is left exactly as it was.

## What it installs

**System packages (apt).** Requested only when missing, so a machine that
already has them never invokes `sudo`:

- `git` — lazy.nvim clones itself and every plugin with `--filter=blob:none`,
  which needs git ≥ 2.19
- `gcc` — compiles the tree-sitter parsers; it also provides `/usr/bin/cc`,
  which is what LazyVim's check probes for
- `curl` — Mason's downloader and the fetcher `nvim-treesitter` uses
- `unzip` — Mason extracts `.zip` assets (stylua, lemminx)
- `ripgrep` — live grep; file finding falls back to base `find` without it
- `fontconfig` and `xz-utils` — `fc-cache` and the `.tar.xz` font archive

**User-local files.** Nothing is written outside `$HOME`:

- Neovim 0.12.5 from the official release tarball, unpacked to
  `~/.local/opt/nvim-linux-<arch>`, then linked to `~/.local/bin/nvim`.
  `~/.local/bin` is already on `PATH` for login shells on Ubuntu, which is why
  Neovim itself needs no rc edit. The version follows `NEOVIM_VERSION` in
  `lib.sh`.
- The Meslo LGM Nerd Font, into `~/.local/share/fonts/MesloLGMNerdFont`.
  Client-side only: without it Neovim runs fine and icons render as boxes.
- A symlink from `~/.config/nvim` to this repo's `.config/nvim`.
- Starship, from the official release tarball into `~/.local/bin/starship`, plus
  a symlink from `~/.config/starship.toml` to this repo's copy. The release is
  used instead of Ubuntu's `starship` package because that build is 1.22.1 while
  upstream is 1.27.0, and it depends on three icon-font packages the Nerd Font
  already covers. It needs no runtime: one static binary.

**The one shell edit.** Starship is inert until a shell initialises it, so the
installer appends a three-line block to `~/.bashrc`: a comment marking where it
came from, a `PATH` export for `~/.local/bin`, and
`eval "$(starship init bash)"`. Each line is added only when it is absent, so a
re-run never duplicates it. `--no-starship` skips the binary, the config link
and the block together; nothing else in the installer touches a shell rc file.

**First-run bootstrap.** One headless Neovim session performs all of it:

- the LazyVim plugin set, installed by `:Lazy! sync`
- 24 tree-sitter parsers, compiled locally by that same sync: LazyVim's default
  list plus `sql`. The shared config also asks for `c_sharp`, so a full
  bootstrap actually compiles 25 parsers (26 `.so` files, because `xml` pulls in
  `dtd`) — `c_sharp` needs only `gcc`, so it costs nothing. The 24 in the
  installer are the minimum it verifies.
- 7 prebuilt Mason binaries:

  | Tool                  | Provides                                     |
  | --------------------- | -------------------------------------------- |
  | `stylua`              | Lua formatter                                |
  | `shfmt`               | shell formatter                              |
  | `lua-language-server` | `lua_ls` language server                     |
  | `marksman`            | Markdown language server                     |
  | `lemminx`             | XML language server                          |
  | `shellcheck`          | shell linter                                 |
  | `tree-sitter-cli`     | parser compiler (binary named `tree-sitter`) |

  These are the tools in the config that ship as prebuilt binaries, and they
  land in `~/.local/share/nvim/mason/bin`. The config may request one or two
  more depending on which runtimes the machine happens to have (next section).

## Where things end up

- `~/.local/opt/nvim-linux-<arch>/` — the Neovim tarball
- `~/.local/bin/nvim` — symlink into the tarball
- `~/.local/share/nvim/lazy/` — plugins
- `~/.local/share/nvim/site/parser/` — compiled parsers
- `~/.local/share/nvim/mason/` — Mason packages and their binaries
- `~/.local/share/fonts/MesloLGMNerdFont/` — the font
- `~/.config/nvim` — symlink to this repo's `.config/nvim`
- `~/.local/bin/starship` — the prompt binary
- `~/.config/starship.toml` — symlink to this repo's `.config/starship.toml`
- `~/.bashrc` — the three-line Starship block

Plugins, parsers and Mason tools all live inside Neovim's data directory, so the
whole editor install is one tree plus one symlink. Starship is the only piece
outside that tree, and it stays within `~/.local/bin`, `~/.config` and the
`.bashrc` block.

## How the config adapts

The config is shared with the full profile, so it asks for runtime-dependent
tools only when their runtime is on `PATH`. On a machine provisioned by
`install-ubuntu.sh` every runtime exists and all of them are requested; on a
Neovim-only machine the list shrinks instead of logging one failed install per
tool.

- **Mason tools** (`mason.lua`) — `lemminx`, `marksman` and `shellcheck` are
  always requested. The Node-based group (`bash-language-server`, `css-lsp`,
  `html-lsp`, `json-lsp`, `sqlls`, `prettierd`, `eslint_d`, `htmlhint`,
  `jsonlint`, `markdownlint-cli2`) is added only when `node` is on `PATH`,
  `csharpier` only when `dotnet` is, and `xmlformatter` only when `python3` can
  build a virtualenv.
- **Language servers** (`lspconfig.lua`) — `roslyn_ls` needs .NET and `sqlls`
  needs Node; each is enabled only when its runtime is present, otherwise
  LazyVim would try to start a server that cannot exist.
- **Linters** (`linting.lua`) — `nvim-lint` runs a linter's command directly, so
  a missing `eslint_d` or `luacheck` produced `ENOENT` on every lint pass. Each
  filetype is wired only when its linter is on `PATH`. `shellcheck` is always
  available because this installer installs it.
- **`options.lua`** — the `DOTNET_ROOT`/mise resolution only shells out to
  `mise` when `mise` exists, so a machine with no .NET tooling has nothing to
  resolve and raises no error.

On a Neovim-only box the practical result is: no Node-based formatting or
linting for JS/TS/JSON/CSS/HTML/YAML, no C# language server, no `luacheck`, and
`nvim-lint`/Mason stay silent instead of erroring. Lua still formats with
`stylua`, shell still formats with `shfmt` and lints with `shellcheck`, and
Lua/Markdown/XML language servers still work.

`tmux` is not installed and `~/.config/tmux` is not linked, but the config is
unchanged: `vim-tmux-navigator` is inert without tmux, and `C-h/j/k/l` still
move between Neovim windows.

## Verify the install

```bash
~/.local/bin/nvim --version                     # NVIM v0.12.5
~/.local/bin/nvim --headless +qa                # no output = no startup errors

# inside Neovim
:checkhealth                                    # lazy, mason, treesitter
:Mason                                          # the Mason tools that apply
:TSInstall                                      # parsers present

# counts, outside Neovim
ls ~/.local/share/nvim/site/parser/*.so | wc -l  # 26 on a full bootstrap
ls ~/.local/share/nvim/mason/bin                 # 7 binaries
~/.local/bin/starship --version                  # starship 1.27.0
```

Language servers attach by filetype, which is the quickest functional check:

- `.lua` → `lua_ls`
- `.md` → `marksman`
- `.xml` → `lemminx`
- `.sh` → no server (shellcheck is a linter, surfaced via `nvim-lint`)

The installer prints a final report with the parser and Mason tool counts, and
warns when either is short of the expected number.

## Removing it

The install is fully user-local, so removal is a few deletes and a symlink:

```bash
rm ~/.local/bin/nvim                 # symlink
rm -rf ~/.local/opt/nvim-linux-*     # the editor
rm -rf ~/.local/share/nvim           # plugins, parsers, Mason tools
rm ~/.config/nvim                    # symlink into this repo
rm ~/.local/bin/starship             # the prompt
rm ~/.config/starship.toml           # symlink into this repo
rm -rf ~/.local/share/fonts/MesloLGMNerdFont   # optional: the font
```

Delete the `~/.config/nvim` symlink rather than the directory it points at, or
the repo's config goes with it. Nothing in `/etc` needs undoing, because nothing
in `/etc` was touched. Starship also leaves three lines in `~/.bashrc` — the
`# Starship prompt -- added by setup-starship-ubuntu.sh` marker, the `PATH`
export and the `eval` line — which have to be deleted by hand, since the
installer never removes what it appended.

## Troubleshooting

- **Bootstrap appears to finish instantly, or reports missing tools.**
  `:MasonInstall` only exists once `mason.nvim` is loaded, and Mason installs
  asynchronously. The installer handles both (`:Lazy load mason.nvim`, then a
  bounded wait for the binaries on disk); a hand-rolled equivalent needs the
  same two steps.
- **`:TSUpdate` says "All parsers are up-to-date" while a parser is missing.**
  nvim-treesitter checks its own revision files, not the compiled `.so`, so a
  deleted parser is reported as current. `:TSInstall <lang>` forces it.
- **`nvim: command not found` in a script or a non-login shell.** `~/.local/bin`
  is on `PATH` through `~/.profile`, which login shells read. Call
  `~/.local/bin/nvim` directly, or add the export to `~/.profile`.
- **Parsers fail to compile.** `gcc` must be installed and reachable as `cc`,
  and `tree-sitter` must be on `PATH` (Mason's copy lives in
  `~/.local/share/nvim/mason/bin`, which `options.lua` prepends).
- **`xmlformatter` is missing from the Mason list.** It is a Python package, so
  it is requested only when `python3 -c "import ensurepip"` succeeds — that
  import is what the distro's `python3-venv` package provides, and Mason needs
  it to build the virtualenv it installs into. On Ubuntu `ensurepip` is not part
  of the base `python3`, so a machine provisioned by this installer usually
  lands here: XML formatting is unavailable and nothing fails.
  `sudo apt install python3-venv` and restart Neovim to get it.

## Overrides

| Variable               | Default             | Effect                          |
| ---------------------- | ------------------- | ------------------------------- |
| `NEOVIM_INSTALL_ROOT`  | `$HOME/.local/opt`  | where the tarball is unpacked   |
| `NEOVIM_VERSION`       | `0.12.5` (`lib.sh`) | pinned Neovim release           |
| `BOOTSTRAP_TIMEOUT_MS` | `900000`            | how long the bootstrap may take |
| `STARSHIP_URL`         | upstream `latest`   | pin a specific Starship release |
| `STARSHIP_BIN_DIR`     | `$HOME/.local/bin`  | where the prompt binary lands   |

```bash
NEOVIM_VERSION=0.12.5 NEOVIM_INSTALL_ROOT="$HOME/.local/opt" \
  ~/dotfiles/install-nvim-ubuntu.sh
```

## Relationship to install-ubuntu.sh

|                 | `install-ubuntu.sh`                                             | `install-nvim-ubuntu.sh`                   |
| --------------- | --------------------------------------------------------------- | ------------------------------------------ |
| Trigger         | `install.sh` dispatch, or by hand                               | by hand only                               |
| System packages | 17 apt packages, ~498 resolved, ~313 MiB                        | 7 apt packages                             |
| Neovim          | `~/.local/opt`, no `sudo`                                       | `~/.local/opt`, no `sudo`                  |
| Tools           | tmux, TPM, git-delta, lazygit, gh, .NET SDK, LuaRocks, Node/npm | Neovim, font and Starship                  |
| Shared env      | —                                                               | full parser set; runtime-gated Mason tools |

Neither installer changes the other, and both leave `.config/nvim` untouched.
