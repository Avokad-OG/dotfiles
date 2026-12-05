# dotfiles

Configs and installers for Neovim (LazyVim), tmux, git, Starship, the shell tools
and — on macOS — kitty plus the graphical apps. Installs on macOS and the Debian
family (Ubuntu, Debian, Raspberry Pi OS).

There is no Arch support. `.config/hypr` and `etc/keyd/default.conf` are still
tracked here as live configs for machines that already have Hyprland and keyd, but
no installer in this repo places them.

## Supported systems

- [Ubuntu / Debian](docs/ubuntu-setup.md) — `install-debian.sh`, profiles `regular`, `vm`, `pi`
- [Raspberry Pi OS](docs/pi-setup.md) — the same script, `pi` is chosen automatically on 64-bit Trixie
- [macOS](docs/macos-setup.md) — `install-macos.sh`, one profile

## Install

```bash
git clone <repo-url> ~/dotfiles
~/dotfiles/install.sh          # detects the OS and runs the matching installer
```

`install.sh` only dispatches: macOS goes to `install-macos.sh`, the Debian family to
`install-debian.sh`. On the Debian family it asks which profile to install when a
terminal is attached — `regular`, `vm` or `pi`, the three that have an apt installer —
and `--profile` answers the same question.

| Flag               | Effect                                                                         |
| ------------------ | ------------------------------------------------------------------------------ |
| `--profile <name>` | which profile to install; also answers the prompt, so the run stays unattended |
| `--check`          | validate the manifest, print the resolved footprint, install nothing           |
| `--no-bootstrap`   | skip the editor bootstrap; the first `nvim` launch then does it itself         |
| `-h`, `--help`     | usage and the profile list                                                     |

Run `--check` first on a new machine. It resolves everything the profile would
install and touches nothing:

```console
$ ./install-debian.sh --profile vm --check
[INFO] profile: vm (x86_64)
profile: vm
  manager: apt
  blocks:  neovim eza zoxide fd-find fzf tree bat font starship git
  neovim           apt 11 brew 6  cask 0  mason 17 parsers 25 links 3  steps 5
  eza              apt 1  brew 1  cask 0  mason 0  parsers 0  links 1  steps 1
  …
  totals:  apt 22  brew 17  cask 1  mason 17  parsers 25  links 6  steps 16
```

## Profiles

A profile is a list of blocks in `manifest.sh`. Blocks are ordered: a block may only
require one that appears earlier.

| Profile   | Blocks | For                                                                                              |
| --------- | ------ | ------------------------------------------------------------------------------------------------ |
| `regular` | 13     | the full workstation: adds the .NET SDK and C# tooling, tmux with TPM, and the WezTerm config    |
| `vm`      | 10     | editor and shell tooling plus git: no .NET SDK, no tmux, no WezTerm                              |
| `pi`      | 10     | the same list as `vm`, named so the dispatcher can report the machine it detected                |
| `macos`   | 14     | the workstation blocks plus the .NET SDK, tmux, the zsh plugin set and the GUI casks; no WezTerm |

`manifest.sh` is the source of truth for these lists; `--check` prints them resolved.

## What an install runs

`apply_profile` runs the same phases for every profile:

1. **validate** — blocks exist, arrays are accounted for, steps are real functions, links and requirements are sane.
2. **resolve** — one ordered, de-duplicated package/tool/link/step list per profile.
3. **packages** — one call, provided by the platform's installer: `apt-get install` on the Debian family, one generated `brew bundle` on macOS.
4. **links** — every declared repo path symlinked into place; an existing path is never overwritten.
5. **steps** — each block's own installs, in profile order.
6. **bootstrap and report** — one headless `nvim` session that installs plugins, parsers and Mason tools, then the resolved footprint with what was done.

The code that implements this is in the repo root and `lib/`; the contract for a block
is in [`features/BLUEPRINT.md`](features/BLUEPRINT.md).

## After the first run

The installer boots Neovim once at the end, so plugins, tree-sitter parsers and Mason
tools are already there and the first `nvim` is silent. tmux still needs one
`prefix + I` for its plugins. Shared post-install steps, reloads, the git config and
the override variables live in **[Usage](docs/usage.md)**.

## Updating

```bash
cd ~/dotfiles && git pull && ./install.sh --check   # see what changed
./install.sh                                        # apply; already-installed work is skipped
```

Re-running is safe by design: packages already present are skipped, and links already
pointing at the repo are reported and left alone. The only writes outside `$HOME` are
packages, through the platform's package manager. When an installer ever replaces a
path it owns, it moves the old one to `<path>.bak.repo-<epoch>` first.

## What a fresh clone does not include

- `~/.config/git/config.local` — your name, email and credential helper. The tracked
  git config includes it; create it by hand (see [Usage](docs/usage.md)).
- Overrides exported in your shell — pins default in `lib.sh`, and `--check` shows the
  versions a run would use.
- Anything the installers do not manage: this repo has no uninstaller, and removing a
  block from a profile does not remove what it already installed.

## Layout

```text
install.sh            OS dispatcher
install-debian.sh     Debian family: flag parsing, apt package phase, one profile
install-macos.sh      macOS: Xcode + Homebrew preludes, brew package phase, one profile
manifest.sh           profiles -> blocks (data only)
lib.sh                version pins, then the list of lib/ files
lib/                  the library: log, shell, links, packages, manifest, validate, rc, runner
features/             one file per block: what it installs, links and runs
features/BLUEPRINT.md how to write a block
.config/
├── nvim/             -> ~/.config/nvim            (LazyVim)
├── tmux/             -> ~/.config/tmux            (tmux.conf)
├── git/config        -> ~/.config/git/config      (includes untracked config.local)
├── kitty/            -> ~/.config/kitty           (macOS)
├── hypr/             -> ~/.config/hypr            (Hyprland; tracked, not installed)
└── starship.toml     -> ~/.config/starship.toml   (Starship prompt)
.markdownlint-cli2.jsonc -> ~/.markdownlint-cli2.jsonc
.prettierrc.json         -> ~/.prettierrc.json
etc/keyd/default.conf    (keyd remap; tracked, not installed)
docs/                 usage + one guide per supported system
```

## Troubleshooting

- **`unknown profile` / `unknown option`** — the profile list is in `manifest.sh`; `-h` prints it.
- **`install-macos.sh must be run on macOS`** — the dispatcher should have routed it; run `install-debian.sh` on Linux.
- **`bad substitution` on macOS** — bash 3.2. The installer detects it, installs a current bash through Homebrew and re-runs itself; nothing is installed before that.
- **`nvim is not installed; nothing to bootstrap`** — the run used `--no-bootstrap`, or a bootstrap after a manual uninstall. Launch `nvim` once, or re-run without the flag.
- **`gh is not installed`** — the block's package phase did not run; `--check` shows whether `gh` is in the profile's apt list.
