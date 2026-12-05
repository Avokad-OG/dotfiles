# Usage

Steps and options that apply to most setups after the OS installer has run.
Installer flags (`--profile`, `--check`, `--no-bootstrap`) and the profile lists are
in the [README](../README.md); per-OS behavior lives in the individual OS guides
([Ubuntu](ubuntu-setup.md), [Pi](pi-setup.md), [macOS](macos-setup.md)). This page
covers what is shared.

## Shell requirement

The installers need bash 4 or newer. Every Debian-family release ships it; macOS
ships 3.2 and the installer fetches a current bash through Homebrew and re-runs
itself. Nothing is installed before that check.

## First run after install

These run once, on every new machine:

1. **Neovim / plugins / tools** — the installer does this itself, in one
   headless session after everything else is in place: lazy.nvim installs the
   configured plugins (versions pinned in `.config/nvim/lazy-lock.json`) and
   Mason installs the LSPs, linters and formatters from the profile's tool list.
   Starting `nvim` afterwards should therefore be silent. If the run used
   `--no-bootstrap`, the first launch does that work instead.
   - Tools the platform packages itself (rather than the editor's own tool manager)
     are not visible in `:Mason` and are not updated by it, even though the config
     uses them. If one of them is missing, `--check` shows what the profile declares
     and the OS guide explains how that platform builds it.
2. **tmux / TPM** — reload the config (`prefix + q` does this via the
   `reload` binding) and press `prefix + I` (capital I) once to install the
   TPM plugins configured in `.config/tmux/tmux.conf`.
   - Session persistence: `prefix + Ctrl-s` saves the tree, `prefix + Ctrl-r`
     restores it; continuum auto-saves every 15 minutes and auto-restores on
     server start. Set `@continuum-restore 'off'` in tmux.conf to keep
     auto-save but disable auto-restore.

## git config

The tracked `.config/git/config` is symlinked to `~/.config/git/config` by
every installer. It holds the portable settings — aliases, merge/diff
defaults, and the `delta` pager theme.

Machine-specific, identifying values must not be committed. Put them in
`~/.config/git/config.local`, a file you create by hand next to the symlink;
the tracked config includes it. Typical contents:

```ini
[user]
  name = Your Name
  email = you@example.com
[credential "https://github.com"]
  helper = !gh auth git-credential
```

That file is intentionally **not** tracked. The `delta` pager that the tracked
config names as `core.pager` is installed by the installers; if `git diff` errors on a
fresh machine, that is the piece to look at.

Every installer appends a `gh()` wrapper to your shell rc so `gh auth login`
and `gh auth setup-git` write git credentials into `config.local` (via
`GIT_CONFIG_GLOBAL`) instead of the tracked file, and it then offers to run
`gh auth login` interactively. For a one-off outside an interactive shell,
run `GIT_CONFIG_GLOBAL=~/.config/git/config.local gh auth login`.

If a machine still has a `~/.gitconfig`, it shadows `~/.config/git/config`
(git reads it last, and `git config --global` writes there). Remove it — or
move its machine-specific values into `config.local` — on machines migrated
from `~/.gitconfig`.

## Environment overrides (installer tuning)

The installers pull their defaults from `lib.sh` as `${VAR:-default}`, so they
can be overridden per-run with an environment variable. Inline for one run:

```bash
# follow upstream (default), or pin the editor to one release
NEOVIM_VERSION=0.12.5 ./install-debian.sh
```

Or exported before the dispatcher:

```bash
export DOTNET_VERSION=10.0.404
export NEOVIM_INSTALL_ROOT="$HOME/.local/opt"
./install.sh
```

Supported overrides (defaults live in `lib.sh`):

| Variable                 | Default                    | Used for                                                     |
| ------------------------ | -------------------------- | ------------------------------------------------------------ |
| `DOTNET_DIR`             | `~/.dotnet`                | .NET SDK installation directory                              |
| `DOTNET_VERSION`         | `10.0.404`                 | .NET SDK version (profiles with the .NET block)              |
| `LUA_VERSION`            | `5.4`                      | Lua for `luacheck` (Linux)                                   |
| `LUA_ROCKS_BIN`          | `~/.luarocks/bin`          | luacheck install dir (Linux)                                 |
| `NEOVIM_VERSION`         | `latest`                   | Neovim release to install; `0.12.5` pins one (Debian family) |
| `NEOVIM_INSTALL_ROOT`    | `~/.local/opt`             | Neovim install dir, per user (Debian family)                 |
| `SQLS_VERSION`           | `0.2.48`                   | `sqls` SQL language server (x86_64 assets only)              |
| `CSHARPIER_VERSION`      | `1.2.6`                    | csharpier, the C# formatter                                  |
| `BOOTSTRAP_TIMEOUT_MS`   | `600000`                   | hard cap on the install-time editor bootstrap                |
| `BOOTSTRAP_STALL_MS`     | `180000`                   | give up when the bootstrap stops making progress             |
| `NERD_FONT_URL`          | Official Meslo LG archive  | Nerd Font download URL                                       |
| `DOTNET_INSTALLER_URL`   | Microsoft installer script | .NET install script URL                                      |
| `HOMEBREW_INSTALLER_URL` | Homebrew install script    | Homebrew installer URL (macOS)                               |
| `TPM_REPOSITORY`         | Official TPM repo          | TPM Git repository                                           |

Only override download URLs when you trust the source. If you change
`DOTNET_DIR`, also update Neovim's `DOTNET_ROOT` configuration
(`.config/nvim/lua/config/options.lua`).

## .NET / C# support

The nvim config uses the Microsoft **Roslyn** language server (`roslyn_ls`),
installed and run by Neovim through Mason (the `roslyn-language-server`
package). C# formatting maps to csharpier, which needs the .NET SDK. Edit
path-related config in `.config/nvim/lua/config/options.lua`.

## Editing & reloading configs

Configs are symlinked, so editing the repo file is editing the live file. To
make the running app pick up changes:

- **Neovim** / **kitty** — restart the app.
- **tmux** — `prefix + q` (reload) after editing `.config/tmux/tmux.conf`.
- **git** — no reload needed; the next git command reads the updated config.
- **Starship** — starts fresh per new shell; no reload needed.

## Editor notes (shared)

- **Keymaps** — see [neovim-keymaps.md](neovim-keymaps.md) for the custom
  and default keymaps relevant to this config.
- **Markdown formatting** — `markdownlint-cli2` needs an explicit
  `--config ~/.markdownlint-cli2.jsonc` (the config is passed by
  `.config/nvim/lua/plugins/linting.lua`); Prettier (`prettierd` via
  `.config/nvim/lua/plugins/formatting.lua`) wraps Markdown to 80 cols using
  `~/.prettierrc.json`.
- **Obsidian (optional)** — `.config/nvim/lua/plugins/obsidian.lua` stays
  disabled until a per-machine spec file exists at
  `~/.config/obsidian-nvim/workspaces.lua`. That file returns the `workspaces`
  list (name, path, and per-workspace `overrides` such as the templates
  folder); see the example in the plugin file's header. Workspace paths must
  exist on disk, otherwise they are skipped.

## Client-side

- **Nerd Font** — install a font in the terminal you use, otherwise LazyVim
  and Starship icons render as boxes (e.g. Meslo LG Nerd Font, the same font
  the installers fetch).
- **Clipboard when headless** — with no display server, nvim clipboard uses
  OSC 52; inside tmux most modern terminals support it. See the
  [Ubuntu guide](ubuntu-setup.md) for the headless caveats.
