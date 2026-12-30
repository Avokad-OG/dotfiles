# Omarchy setup

`install-omarchy.sh` covers Omarchy — Arch-based, with its own theme system and a
seeded `~/.config`. What a profile installs and every installer flag are in the
[README](../README.md); this page is what is specific to Omarchy.

## Quick start

```bash
git clone <repo-url> ~/dotfiles
~/dotfiles/install.sh --check   # resolves the omarchy profile; installs nothing
~/dotfiles/install.sh           # the same profile, for real
```

`install.sh` detects Omarchy by the `omarchy` command and hands over to
`install-omarchy.sh`. That marker matters on Arch Linux ARM, where
`/etc/os-release` reports its base distro (`ID=archarm`). There is one profile,
`omarchy`, so nothing is asked. The run is **idempotent**: re-running reports
what is already in place and never overwrites a path it did not create.

## What is specific to pacman

The package phase is one `pacman -S --noconfirm --needed` for the packages the profile
names that are actually missing, so `sudo` is requested only when something has to be
installed. Nothing is upgraded.

Omarchy seeds real files in `~/.config` — the editor config, the prompt config, tmux
and git. A path that is still byte-identical to Omarchy's stock copy is moved to
`<path>.omarchy-stock` and the repo's config links over it; a path that differs from
stock is left alone and reported. The same applies to the directories Omarchy seeds.

Traps that show up as symptoms rather than messages, each one a package the profile
is responsible for having installed:

- **The npm-built editor tools fail to install during the bootstrap.** Arch packages
  `npm` separately from `nodejs`, so `nodejs` alone does not provide it.
- **The editor is missing.** The profile names Omarchy's `neovim` package; the
  installer does not download its own editor here.

## Theme bridge

Omarchy renders `~/.config/omarchy/themed/*.tpl` into the active theme directory on
every `omarchy theme set`, and `omarchy theme refresh` re-renders the current theme
from its templates. The installer links this repo's two templates into that directory:

- `avokad-nvim.lua.tpl` — a base16 palette the Neovim config applies with
  `mini.base16`, and re-applies when the theme changes while the editor is open
- `starship.toml.tpl` — the prompt config, its palette filled from the theme

`~/.config/starship.toml` is then a symlink to the rendered file, so the prompt follows
the theme with no reload. The installer runs `omarchy theme refresh` once so the
rendered files exist straight away.

The Neovim side reads `~/.local/state/omarchy/current/theme/avokad-nvim.lua` and only
takes over the colorscheme when that file exists; on any other machine the saved
colorscheme flow is unchanged.

## Caps Lock (keyd)

The `keyd` block makes Caps Lock a hold layer: hold it and `h/j/k/l` move the
cursor, `i` Delete, `y` PageUp, `u` Home, `o` End, `p` PageDown; tap it for
Escape. The config is `etc/keyd/default.conf`, validated with `keyd check` and
linked to `/etc/keyd/default.conf`; the installer then enables the `keyd` service.

keyd intercepts keys before XKB, so Hyprland's own Caps Lock options never see
the key — Omarchy's default Shift+Caps compose is not active while keyd runs.

```bash
keyd check /etc/keyd/default.conf   # no errors found
systemctl is-active keyd            # active
journalctl -eu keyd -n 20 --no-pager
```

After editing `etc/keyd/default.conf`, run `sudo keyd reload`. If a bad config
locks the keyboard, press Backspace + Escape + Enter together, or
`sudo systemctl stop keyd`.

## Verification

```bash
./install-omarchy.sh --check                     # the resolved footprint for this machine
ls -la ~/.config/nvim ~/.config/starship.toml    # repo config and the rendered theme file
keyd check /etc/keyd/default.conf                # silent
systemctl is-active keyd                         # active
nvim --headless -c qa                            # silent
nvim --headless -c "lua io.stdout:write(vim.g.colors_name .. ' ' .. vim.o.background .. '\n')" -c qa
                                                 # prints: omarchy dark
omarchy theme set nord                           # editor and prompt recolour live
omarchy theme set tokyo-night                    # …and back
tests/omarchy-theming.sh                         # theme bridge assertions
tests/omarchy-installer.sh                       # installer plumbing assertions
```

The installer boots Neovim once at the end, so a silent first launch is the expected
result. With `--no-bootstrap` that work happens on your first interactive launch
instead, and `:Mason` / `:checkhealth vim.pack` show it finishing.

## Removing it

```bash
rm -f  ~/.config/nvim ~/.config/starship.toml
rm -f  ~/.config/omarchy/themed/avokad-nvim.lua.tpl ~/.config/omarchy/themed/starship.toml.tpl
rm -rf ~/.local/share/nvim ~/.local/state/nvim
rm -f  ~/.local/bin/sqls
```

`~/.config/nvim.omarchy-stock` and `~/.config/starship.toml.omarchy-stock` hold the
stock files the installer moved aside — move them back to restore Omarchy's defaults.
The profile writes no shell rc regions on Omarchy (Omarchy's own rc initialises
Starship), and pacman packages are shared with the rest of the system and are left
alone.

To undo the Caps Lock layer:

```bash
sudo systemctl disable --now keyd
sudo rm /etc/keyd/default.conf
omarchy pkg drop keyd
```
