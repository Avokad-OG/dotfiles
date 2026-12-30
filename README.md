# dotfiles

Configs and installers for my machines: the editor, the shell environment and the git
setup, symlinked into place on macOS, the Debian family (Ubuntu, Debian, Raspberry
Pi OS) and Omarchy.

This page covers what the repo can do and the commands to run. What a given install
actually contains is not listed here: it changes, and `--check` prints the current
answer for the machine you are on.

## What it does

- **Symlinks the tracked configs into place.** Editing a file here edits the live
  config; nothing is copied.
- **Installs what is missing** through the platform's own package manager, and only
  what is missing.
- **Boots the editor once** at the end, so the first real launch is silent instead of
  downloading plugins and tooling.
- **Never overwrites what it did not create.** A path that already exists is reported
  and left alone — that is what makes re-running safe.
- **Shows its plan first.** `--check` resolves everything a run would do and prints it
  without touching the machine.

## Install

```bash
git clone <repo-url> ~/dotfiles
~/dotfiles/install.sh --check     # what this machine would get; installs nothing
~/dotfiles/install.sh             # detects the OS and runs the matching installer
```

`install.sh` only dispatches: macOS goes to `install-macos.sh`, the Debian family to
`install-debian.sh` and Omarchy to `install-omarchy.sh`. On the Debian family it asks
which profile to install when a terminal is attached; `--profile` answers the same
question and keeps the run unattended.

| Flag               | Effect                                                                  |
| ------------------ | ----------------------------------------------------------------------- |
| `--profile <name>` | which profile to install; also answers the prompt                       |
| `--check`          | resolve the profile and print the plan, install nothing                 |
| `--no-bootstrap`   | skip the editor bootstrap; the first `nvim` launch then does it instead |
| `-h`, `--help`     | usage and the profile names                                             |

`--check` prints the resolved plan: the profile, which package manager this platform
uses, one line per block, and the totals for packages, editor tools, parsers, links
and steps. Two runs of it are the quickest way to see what a change did.

## What gets installed

[`manifest.sh`](manifest.sh) is the answer. It holds one list per profile, each naming
the blocks that profile contains, and each block in `features/` declares its own
packages, links and steps. Nothing on this page restates those lists — read the file,
or run `--check` to see a profile resolved for the machine you are on.

## Profiles

A profile is a named list of blocks in `manifest.sh`. Each block owns one topic — a
tool, a config, a runtime — and declares its own packages, links and steps, so adding
or removing something is one line there and no change to any script.

| Profile   | What it is for                                                                    |
| --------- | --------------------------------------------------------------------------------- |
| `regular` | this repo's full set, for a workstation (the Debian-family default)               |
| `vm`      | a headless VM: the editor and shell environment, without the C# toolchain or tmux |
| `pi`      | the same selection as `vm`, chosen automatically on 64-bit Raspberry Pi OS        |
| `macos`   | the desktop selection, including the macOS-only extras                            |
| `omarchy` | the editor and the prompt, with the Omarchy theme bridge                          |

`--check --profile <name>` prints what any of them contains right now.

## What an install runs

`apply_profile` runs the same phases for every profile:

1. **validate** — blocks exist, arrays are accounted for, steps are real functions, links and requirements are sane.
2. **resolve** — one ordered, de-duplicated package/tool/link/step list per profile.
3. **packages** — one call, provided by the platform's installer: `apt-get install` on the Debian family, `pacman -S` on Omarchy, one generated `brew bundle` on macOS.
4. **links** — every declared repo path symlinked into place; an existing path is never overwritten (an untouched Omarchy stock config is moved to `<path>.omarchy-stock` first).
5. **steps** — each block's own work, in profile order.
6. **bootstrap and report** — one headless editor session that finishes the tooling the config expects, then the report of what was done.

The code is in the repo root and `lib/`; the contract for writing a block is in
[`features/BLUEPRINT.md`](features/BLUEPRINT.md).

## After the first run

The editor has already been booted, so the first launch should be silent. tmux still
needs one `prefix + I` for its plugins. Shared post-install steps, reloads, the git
config and the override variables live in **[Usage](docs/usage.md)**.

## Updating

```bash
cd ~/dotfiles && git pull
./install.sh --check      # see what changed
./install.sh              # apply; whatever is already in place is skipped
```

Re-running is safe: links already pointing at the repo are reported and left alone,
and nothing outside `$HOME` is written except packages through the platform's package
manager and, on Omarchy, the `keyd` link in `/etc/keyd` and its systemd service. When
an installer has to replace something it created earlier, it moves the old copy to
`<path>.bak.repo-<epoch>` first.

## What a fresh clone does not include

- `~/.config/git/config.local` — your identity and credential helper. The tracked git
  config includes it; create it by hand (see [Usage](docs/usage.md)).
- Overrides exported in your shell — the defaults live in `lib.sh`, and `--check` shows
  the versions a run would use.
- There is no uninstaller, and removing a block from a profile does not remove what an
  earlier run already installed.

## Layout

```text
install.sh        OS dispatcher
install-*.sh      one per platform family: flags, package phase, profile
manifest.sh       profiles -> blocks (data only)
lib.sh, lib/      version pins, then the library — one concern per file
features/         one file per block, plus BLUEPRINT.md for writing one
.config/, etc/    the live configs the installers link into place
docs/             usage and one guide per supported system; editor keymaps live in .config/nvim/keymaps.md
```

`.config/hypr` is tracked as a live config for machines that already run Hyprland;
no installer here places it. `etc/keyd/default.conf` is linked into `/etc/keyd` by
the Omarchy installer.

## Troubleshooting

- **`unknown profile` / `unknown option`** — `-h` prints the names the installers accept.
- **`unknown choice`** at the prompt — the menu lists the profiles that apply to the
  platform it detected; `macos` is not one of them on Linux.
- **`bad substitution` on macOS** — bash 3.2. The installer detects it, installs a
  current bash through Homebrew and re-runs itself; nothing is installed before that.
- **Unsupported OS** — the dispatcher prints the distro it found and what it supports;
  it never guesses.
- **A later step reports something missing** — run `--check` and compare: the gap
  between the plan and the machine is the answer.
