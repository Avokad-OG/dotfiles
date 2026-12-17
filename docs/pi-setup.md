# Raspberry Pi OS Setup

Raspberry Pi OS 64-bit (Trixie/aarch64) is part of the Debian family, so there is
no separate Pi installer: `install.sh` detects it and defaults to `--profile pi`.

```bash
~/dotfiles/install.sh                 # detects the Pi, offers the profiles
~/dotfiles/install-debian.sh --profile pi   # same thing, unattended
```

## What the profile is for

Today `pi` lists the same blocks as `--profile vm`: a workstation selection without
the .NET SDK — which an aarch64 board editing no C# should not pay for — and without
tmux and the WezTerm config. It exists as its own name so the dispatcher can report
the machine it detected. Machines that need the rest take `--profile regular`.

`--check` prints the profile's current contents; nothing here enumerates them.

## Arm64 differences to expect

- `sqls` (the SQL language server) publishes x86_64 Linux releases only. The step
  warns and the editor keeps SQL highlighting without a language server.
- The Mason tools are downloaded per architecture; anything without an arm64
  build is compiled on the spot, so the install-time bootstrap takes longer than on
  x86_64.
  The bootstrap gives up after its time limit, or sooner if it stops making
  progress; on a slow board raise both with `BOOTSTRAP_TIMEOUT_MS` and
  `BOOTSTRAP_STALL_MS`.
- Debian packages `bat` as `batcat`; the shell configuration aliases it.

## Status

The profile is declared and validated, but it has **not** been run on real Pi
hardware yet: package availability was checked against Debian trixie (every apt name
the profile resolves for arm64) and the download assets for arm64 were confirmed, but
nothing has been installed on a board.

## After install

Nothing. The editor bootstrap runs at install time, and this profile has no tmux.
Shared post-install steps and the override knobs are in **[Usage](usage.md)**.
