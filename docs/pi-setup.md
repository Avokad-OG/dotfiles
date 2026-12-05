# Raspberry Pi OS Setup

Raspberry Pi OS 64-bit (Trixie/aarch64) is part of the Debian family, so there is
no separate Pi installer: `install.sh` detects it and defaults to `--profile pi`.

```bash
~/dotfiles/install.sh                 # detects the Pi, offers the profiles
~/dotfiles/install-debian.sh --profile pi   # same thing, unattended
```

## What the `pi` profile installs

The blocks are listed under `PROFILE_PI` in `manifest.sh`:

- **Editor** — the latest Neovim release (arm64 asset), the shared config, and the
  install-time bootstrap of plugins, tree-sitter parsers and Mason tools.
- **Shell tools** — eza, zoxide, fd-find, fzf, tree, bat with its themes, the
  Meslo Nerd Font and Starship.
- **Git tooling** — lazygit, git-delta and the `gh` wrapper.

Today this is the same block list as `--profile vm`: `regular` without the .NET SDK
(229 MB an aarch64 board editing no C# should not pay for), without tmux and without
the WezTerm config. `pi` exists as its own name so the dispatcher can report which
machine it detected. Machines that need the rest take `--profile regular`.

## Arm64 differences to expect

- `sqls` (the SQL language server) publishes x86_64 releases only. The step warns
  and the editor keeps SQL highlighting without a language server.
- The Mason tools are downloaded per architecture; anything without an arm64
  build is compiled on the spot, so the install-time bootstrap takes longer than on
  x86_64.
  The bootstrap gives up after 10 minutes, or 3 minutes without progress — on a
  slow board raise both with `BOOTSTRAP_TIMEOUT_MS` and `BOOTSTRAP_STALL_MS`.
- Debian packages `bat` as `batcat`; the shell configuration aliases it.

## Status

The profile is declared and validated, but it has **not** been run on real Pi
hardware yet: package availability was checked against Debian trixie (all of the
profile's apt names resolve for arm64) and the release assets for nvim, starship,
lazygit and the language servers were confirmed, but nothing has been installed on
a board.

## After install

Nothing. The editor bootstrap runs at install time, and this profile has no tmux.
Shared post-install steps and the override knobs are in **[Usage](usage.md)**.
