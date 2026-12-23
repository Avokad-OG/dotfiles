# Usage

Steps and options that apply to most setups after the OS installer has run.
Installer flags (`--profile`, `--check`, `--no-bootstrap`) and the profile lists are
in the [README](../README.md); per-OS behavior lives in the individual OS guides
([Ubuntu](ubuntu-setup.md), [Pi](pi-setup.md), [macOS](macos-setup.md),
[Omarchy](omarchy-setup.md)). This page
covers what is shared.

## Shell requirement

The installers need bash 4 or newer. Every Debian-family release ships it; macOS
ships 3.2 and the installer fetches a current bash through Homebrew and re-runs
itself. Nothing is installed before that check.

## First run after install

These run once, on every new machine:

1. **Neovim / plugins / tools** — the installer does this itself, in one
   headless session after everything else is in place: the config's `vim.pack.add`
   installs the configured plugins (the `nvim-pack-lock.json` lockfile is
   per-machine and gitignored), `mason-tool-installer` installs the profile's
   LSP/lint/format tools, and `nvim-treesitter` builds the configured parsers.
   Starting `nvim` afterwards should therefore be silent. If the run used
   `--no-bootstrap`, the first launch does that work instead (missing plugins
   install without a confirmation prompt).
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
NEOVIM_VERSION=0.13.0 ./install-debian.sh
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
| `DOTNET_VERSION`         | `10.0.404`                 | .NET SDK version (profiles with the `dotnet` block)          |
| `LUA_VERSION`            | `5.4`                      | Lua for `luacheck` (Linux)                                   |
| `LUA_ROCKS_BIN`          | `~/.luarocks/bin`          | luacheck install dir (Linux)                                 |
| `NEOVIM_MIN_VERSION`     | `0.12`                     | minimum Neovim version required by the config                |
| `NEOVIM_VERSION`         | `latest`                   | Neovim release to install; `0.13.0` pins one (Debian family) |
| `NEOVIM_INSTALL_ROOT`    | `~/.local/opt`             | Neovim install dir, per user (Debian family)                 |
| `SQLS_VERSION`           | `latest`                   | `sqls` SQL language server (follows upstream; pin optional)  |
| `CSHARPIER_VERSION`      | `1.2.6`                    | csharpier, the C# formatter                                  |
| `ROSLYN_LS_VERSION`      | `5.13.0-1.26514.10`        | Roslyn C# language server (`roslyn.nvim`)                    |
| `BOOTSTRAP_TIMEOUT_MS`   | `600000`                   | hard cap on the install-time editor bootstrap                |
| `BOOTSTRAP_STALL_MS`     | `180000`                   | give up when the bootstrap stops making progress             |
| `NERD_FONT_URL`          | Official Meslo LG archive  | Nerd Font download URL                                       |
| `DOTNET_INSTALLER_URL`   | Microsoft installer script | .NET install script URL                                      |
| `HOMEBREW_INSTALLER_URL` | Homebrew install script    | Homebrew installer URL (macOS)                               |
| `TPM_REPOSITORY`         | Official TPM repo          | TPM Git repository                                           |

Only override download URLs when you trust the source. If you change
`DOTNET_DIR`, also update Neovim's `DOTNET_ROOT` configuration
(`.config/nvim/lua/avokad/config/options.lua`).

## .NET / C# support

The C# language server is Microsoft Roslyn, installed by the `dotnet`
block's `dotnet tool` step into `~/.local/bin` as `roslyn-language-server`;
`csharpier` is installed the same way. Both steps are skipped when Neovim is
not installed. The Neovim config uses the `roslyn.nvim` plugin for Roslyn LSP
and solution/project discovery; the plugin is skipped when
`roslyn-language-server` is not executable, so the `vm` and `pi` profiles
(without the `dotnet` block) simply skip it. Edit path-related config in
`.config/nvim/lua/avokad/config/options.lua`.

## Editing & reloading configs

Configs are symlinked, so editing the repo file is editing the live file. To
make the running app pick up changes:

- **Neovim** / **kitty** — restart the app.
- **tmux** — `prefix + q` (reload) after editing `.config/tmux/tmux.conf`.
- **git** — no reload needed; the next git command reads the updated config.
- **Starship** — starts fresh per new shell; no reload needed.

## Editor notes (shared)

- **Keymaps** — see [.config/nvim/keymaps.md](../.config/nvim/keymaps.md) for
  the custom and default keymaps relevant to this config.
- **Markdown formatting** — `markdownlint-cli2` uses the installer-linked
  `~/.markdownlint-cli2.jsonc` (passed by
  `.config/nvim/lua/avokad/plugins/lint.lua`); Prettier (`prettierd` via
  `.config/nvim/lua/avokad/plugins/conform.lua`) wraps Markdown to 80 cols using
  `~/.prettierrc.json`.

## Client-side

- **Nerd Font** — install a font in the terminal you use, otherwise Starship
  and editor icons render as boxes (e.g. Meslo LG Nerd Font, the same font the
  installers fetch).
- **Clipboard when headless** — with no display server (a VM over SSH, or a
  Rex remote session) Neovim sends copies as OSC 52 to the terminal, which
  puts them on the OS clipboard. Use `<leader>y` to copy (plain `y` stays in
  Neovim's registers) and `<leader>p` to paste; the terminal may prompt for
  clipboard read access. On a desktop with a display, `wl-copy`/`xclip`/
  `pbcopy` do the work as before.
