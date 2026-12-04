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
- **Homebrew** — installed when missing. It is **not** upgraded: the profile names
  what this repo installs, and upgrading the rest of the machine is not a
  dotfile's job. The prelude also puts Homebrew's prefix on `PATH` for the rest of
  the run: a shell started before Homebrew existed reaches `brew` through its
  absolute path while `gh`, `bat` and `nvim` stay invisible, so every step that
  shells out to a formula would fail to find it.

## What the `macos` profile installs

The blocks are listed under `PROFILE_MACOS` in `manifest.sh`. Each block declares
its Homebrew names beside its apt names, and the platform decides which set runs:

- **Editor** — `neovim` from Homebrew (latest, not pinned), the shared config, and
  the install-time bootstrap of plugins, parsers and Mason tools.
- **Shell** — eza, zoxide, fd, fzf, tree, bat with its themes, the Meslo Nerd Font
  cask, and **Starship** as the prompt in `~/.zshrc`.
- **zsh plugins** — autosuggestions and syntax highlighting, sourced from the
  Homebrew prefix in upstream's order.
- **Workstation** — tmux with TPM, and the git tooling (gh, git-delta, lazygit).
- **Applications** — kitty, VS Code, 1Password, Logi Options+, Element, UTM,
  ChatGPT and the Tailscale daemon, in the `macos-apps` block. kitty's tracked
  config is linked with them.
- **.NET** — the SDK into `~/.dotnet`, with `DOTNET_ROOT` and `PATH` written to
  `~/.zshrc` (Mason installs the Roslyn language server itself on first nvim use).

The Brewfile is **generated** at install time from those lists and handed to
`brew bundle`, so there is one source of truth: the blocks.

## What changed from the old installer

- Powerlevel10k is gone; the prompt is Starship, the same as Linux.
- Neovim comes from Homebrew instead of the pinned release, so a Mac tracks
  upstream.
- `brew update && brew upgrade` is gone.
- First launch no longer installs anything: the bootstrap runs at install time.
- Dropped from the machine's footprint, deliberately: `wget` and `nvm` — nothing
  in the blocks calls them. Python stays, at the versioned keg `python@3.14`,
  because Homebrew has no unversioned `python` formula.

## Status

The profile resolves and its package lists are proven, but **nothing here has run
on a Mac**: it was developed on Linux, where the macOS branch is exercised with a
stubbed `uname` and a stubbed `brew` — the generated Brewfile is checked, `brew
bundle` is not. Treat the first real run as the test.

## After install

First-run steps (tmux TPM controls) and installer override knobs are shared — see
**[Usage](usage.md)**.

> Tip: to run Ubuntu in a VM on this Mac and use a shared folder, see
> [activate the UTM shared folder on the guest](https://dev.to/smyekh/the-oci-developers-workflow-bridging-your-mac-and-local-vm-with-a-shared-folder-34ic).
