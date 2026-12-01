# Neovim-only Setup (install-nvim-ubuntu.sh)

A standalone installer that sets up Neovim and nothing else. Every editor
dependency is either a prebuilt binary or shipped inside Neovim's own data
directory, so no Node, Python, .NET or LuaRocks toolchain has to exist on the
machine.

Use it when the box only needs an editor. For the full profile — tmux, git
delta, lazygit, the .NET SDK, Lua tooling, Starship — use `install-ubuntu.sh` as
described in [Ubuntu / Debian Setup](ubuntu-setup.md) instead.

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

**User-local files.** Nothing is written outside `$HOME`, and no shell rc file
is edited:

- Neovim 0.12.5 from the official release tarball, unpacked to
  `~/.local/opt/nvim-linux-<arch>`, then linked to `~/.local/bin/nvim`.
  `~/.local/bin` is already on `PATH` for login shells on Ubuntu, which is why
  no rc edit is needed. The version follows `NEOVIM_VERSION` in `lib.sh`.
- The Meslo LGM Nerd Font, into `~/.local/share/fonts/MesloLGMNerdFont`.
  Client-side only: without it Neovim runs fine and icons render as boxes.
- A symlink from `~/.config/nvim` to this repo's `.config/nvim`.

**First-run bootstrap.** One headless Neovim session performs all of it:

- the LazyVim plugin set, installed by `:Lazy! sync`
- 24 tree-sitter parsers, compiled locally by that same sync: LazyVim's default
  list plus `sql`. `c_sharp` is deliberately not among them.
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

  These are the only tools in the config that ship as prebuilt binaries, and
  they land in `~/.local/share/nvim/mason/bin`.

## Where things end up

- `~/.local/opt/nvim-linux-<arch>/` — the Neovim tarball
- `~/.local/bin/nvim` — symlink into the tarball
- `~/.local/share/nvim/lazy/` — plugins
- `~/.local/share/nvim/site/parser/` — compiled parsers
- `~/.local/share/nvim/mason/` — Mason packages and their binaries
- `~/.local/share/fonts/MesloLGMNerdFont/` — the font
- `~/.config/nvim` — symlink to this repo's `.config/nvim`

Plugins, parsers and Mason tools all live inside Neovim's data directory, so the
whole editor install is one tree plus one symlink.

## What it deliberately leaves out

The config in this profile is trimmed to match, so these are not "missing" —
installing them would have no consumer:

- **tmux** — no tmux binary, no TPM, no `~/.config/tmux` symlink, and the
  `vim-tmux-navigator` plugin is gone. `C-h/j/k/l` still move between Neovim
  windows, now via `<C-w>{h,j,k,l}`.
- **Roslyn and the .NET SDK** — no `roslyn_ls`, no `csharpier`, no `DOTNET_ROOT`
  handling in `options.lua`, and no `c_sharp` parser.
- **npm-based tools** — `bash-language-server`, the CSS/HTML/JSON language
  servers, `sqlls`, `prettierd`, `eslint_d`, `htmlhint`, `jsonlint` and
  `markdownlint-cli2` all need a Node runtime, so they are out of `mason.lua`.
  Formatting for JS/TS/JSON/CSS/HTML/YAML is therefore unavailable in this
  profile.
- **`luacheck` and `xmlformatter`** — they need LuaRocks and a Python venv
  respectively. `stylua` still formats Lua; `shellcheck` still lints shell.

## Verify the install

```bash
~/.local/bin/nvim --version                     # NVIM v0.12.5
~/.local/bin/nvim --headless +qa                # no output = no startup errors

# inside Neovim
:checkhealth                                     # lazy, mason, treesitter
:Mason                                           # 7 packages installed
:TSInstall                                       # 24 parsers present

# counts, outside Neovim
ls ~/.local/share/nvim/site/parser/*.so | wc -l  # 25 (sql, plus dtd for xml)
ls ~/.local/share/nvim/mason/bin                 # 7 binaries
```

Language servers attach by filetype, which is the quickest functional check:

- `.lua` → `lua_ls`
- `.md` → `marksman`
- `.xml` → `lemminx`
- `.sh` → no server (shellcheck is a linter, surfaced via `nvim-lint`)

The installer prints a final report with the parser and Mason tool counts, and
warns when either is short of the expected number.

## Removing it

The install is fully user-local, so removal is three deletes and one symlink:

```bash
rm ~/.local/bin/nvim                 # symlink
rm -rf ~/.local/opt/nvim-linux-*     # the editor
rm -rf ~/.local/share/nvim           # plugins, parsers, Mason tools
rm ~/.config/nvim                    # symlink into this repo
rm -rf ~/.local/share/fonts/MesloLGMNerdFont   # optional: the font
```

Delete the `~/.config/nvim` symlink rather than the directory it points at, or
the repo's config goes with it. Nothing in `/etc` needs undoing, because nothing
in `/etc` was touched.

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

## Overrides

| Variable               | Default             | Effect                          |
| ---------------------- | ------------------- | ------------------------------- |
| `NEOVIM_INSTALL_ROOT`  | `$HOME/.local/opt`  | where the tarball is unpacked   |
| `NEOVIM_VERSION`       | `0.12.5` (`lib.sh`) | pinned Neovim release           |
| `BOOTSTRAP_TIMEOUT_MS` | `900000`            | how long the bootstrap may take |

```bash
NEOVIM_VERSION=0.12.5 NEOVIM_INSTALL_ROOT="$HOME/.local/opt" \
  ~/dotfiles/install-nvim-ubuntu.sh
```

## Keeping the two profiles apart

`install-nvim-ubuntu.sh` links the same `.config/nvim` every other installer
does. The trimmed config and the full one are therefore different commits of
this repo, not different files on disk — a machine runs whichever branch or
commit is checked out.
