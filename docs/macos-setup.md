# macOS Setup

macOS is a first-class profile, not its own installer: `install.sh` detects it and
runs `install-macos.sh`, which is a flag loop over `--profile macos`.

```bash
~/dotfiles/install.sh                       # detects macOS, runs the macos profile
~/dotfiles/install-macos.sh --check         # resolve the profile, install nothing
```

## Requirements

**The repo must live on the machine's own disk.** Not on a VM shared folder, a
network mount or a removable volume: this installer symlinks repo paths into
`~/.config` and `$HOME` and runs scripts from the repo, so a path that can
disappear leaves every config dangling. Run from `~/dotfiles`, cloned inside the
guest.

**bash 4 or newer.** macOS ships **bash 3.2** at `/usr/bin/bash`, while this machinery needs bash 4 or
newer (associative arrays, `mapfile`). The installer notices, installs a current
bash through Homebrew — installing Homebrew first when it is missing — and re-runs
itself under it. Nothing is installed before that check.

If you would rather not wait for it, `brew install bash` first and run
`/opt/homebrew/bin/bash ~/dotfiles/install-macos.sh`.

## Two preludes, then the profile

Xcode Command Line Tools and Homebrew cannot be blocks: every block's package list
depends on Homebrew existing, and a block step runs *after* the package phase. So
the installer prepares those two first, then hands over to the same
`apply_profile` the Debian family uses.

- **Xcode Command Line Tools** — requested via `xcode-select --install`, or through
  Software Update when Apple offers them there. Interrupting stops the installer
  with a cancellation message.
- **Homebrew** — installed when missing. It is **not** upgraded as a whole: the
  profile names what this repo installs, and upgrading the rest of the machine is not
  a dotfile's job; the Neovim step upgrades only `neovim` when it is below
  `NEOVIM_MIN_VERSION`. The prelude also puts Homebrew's prefix on `PATH` for the
  rest of the run: a shell started before Homebrew existed reaches `brew` through its
  absolute path while a formula's own binaries stay invisible, so every step that
  shells out to one would fail to find it. The versioned Python keg Homebrew provides
  is keg-only, so its interpreter is reachable only through its
  `opt/<formula>/libexec/bin` directory, which the same prelude adds to `PATH`.

## What is different here

The contents of the profile are not listed on this page — `--check` prints them. What
differs from the Linux side is behaviour:

- **Package phase** — one `Brewfile` is **generated** from the profile's blocks at
  install time and handed to `brew bundle`, so the blocks stay the only source of
  truth. Casks in that file can prompt for a password, so the run is not fully
  unattended the first time.
- **Editor** — installed by Homebrew rather than from a pinned release, so a Mac
  tracks upstream. The installer requires `NEOVIM_MIN_VERSION` (0.13+) and runs
  `brew upgrade neovim` when the formula on `PATH` is older.
- **Prompt and plugins** — the shell is zsh, so the prompt init and the plugin
  sourcing go into `~/.zshrc`, with the plugin scripts read from the Homebrew prefix
  in the order upstream requires.
- **.NET** — the SDK goes into `~/.dotnet`, with `DOTNET_ROOT` and `PATH` written to
  `~/.zshrc`; `csharpier` and `roslyn-language-server` are installed by the
  `dotnet` steps into `~/.local/bin` when Neovim is installed.
- **SQL language server** — `sqls` is built natively with Go into `~/.local/bin`
  (upstream's macOS release asset is x86_64 only), so Apple Silicon gets a native
  server.
- **Graphical applications** — installed as casks, so they land in `/Applications`
  rather than in `$HOME`, and a linked config for one of them is all the repo does.

## Status

It runs on Apple Silicon: the first real run completed the package phase, the links
and the editor bootstrap, and the three defects it exposed — Neovim resolved only
through the managed install root, Homebrew's prefix missing from `PATH`, and the
bash re-exec not naming the script — are fixed.

What has not been exercised: an install in which a cask asks for a password, and a
from-scratch machine with no Homebrew at all (the bootstrap path). Treat those as the
next thing to watch rather than as proven.

## After install

First-run steps (tmux TPM controls) and installer override knobs are shared — see
**[Usage](usage.md)**.

> Tip: to run Ubuntu in a VM on this Mac and use a shared folder, see
> [activate the UTM shared folder on the guest](https://dev.to/smyekh/the-oci-developers-workflow-bridging-your-mac-and-local-vm-with-a-shared-folder-34ic).
