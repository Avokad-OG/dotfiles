# AGENTS.md

Rules for changing this repo, so an addition stays in the model: one declarative
source, one block per topic, one place per fact, nothing installed twice. There is no
CI — the checks under **Verify** are the gate.

## Hard limits

- **Never commit secrets or identifying data**: credentials, keys, tokens, auth state,
  personal account or host names, IP addresses, or absolute home paths. Use `~` and
  placeholders; real values live in gitignored files or credential stores.
- **Only tracked files.** Never edit ignored per-machine state: `.config/nvim/nvim-pack-lock.json`,
  `.config/tmux/plugins/`, `.config/git/config.local`, `.config/obsidian-nvim/`, `tt.*`, `foo.*`.
- **Configs here are live.** An edit is an edit on every machine, and everything must stay
  valid on macOS, the Debian family, Raspberry Pi OS and Omarchy. Guard what is not portable.
- **Comments describe the file they are in** — that code's what and why — never another
  file's job or the repo layout.
- `.config/hypr` is tracked for machines that already run it; nothing here installs or
  links it. `etc/keyd/default.conf` is linked into `/etc/keyd` by the Omarchy `keyd`
  block, so a change to either is still live on those machines.
- This file stays rules-only.

## Where things belong

- `install.sh` — OS detection and dispatch. Nothing else.
- `install-*.sh` — one per platform family, each declaring a default profile, its
  `install_packages` hook, and an `installer_prelude` only when its package manager
  cannot install itself. Flags, profile validation, architecture probe and the phase
  order all come from `installer_main` in `lib/runner.sh`; never copy that loop.
- `manifest.sh` — data only, no code. One array per profile, ordered, with `_requires`
  satisfied by an earlier block. A new profile also joins `PROFILE_NAMES` and the family
  list that may offer it (`DEBIAN_PROFILES` / `MACOS_PROFILES` / `OMARCHY_PROFILES`).
- `features/<name>.sh` — one block, one topic, filename equal to its manifest token. It
  declares its own package names per platform side by side (`_apt`, `_brew`, `_pacman`,
  `_cask`) and any of `_mason`, `_parsers`, `_links`, `_requires`, `_steps`. Key names and
  validation rules: [`features/BLUEPRINT.md`](features/BLUEPRINT.md).
- `lib/` — shared mechanics only, one concern per file (`log`, `shell`, `links`,
  `packages`, `manifest`, `validate`, `rc`, `runner`). A new shared function goes in the
  file whose concern it is. `lib.sh` holds the version pins and the source list, nothing
  else. No block logic, and no `if is_macos` branch — that is what `install_packages` is for.
- Never add a package name, an install path or a shell-rc edit to an `install-*.sh` or to
  `lib/`: those belong to the block that owns the tool.
- `.config/nvim/` — `lua/avokad/config/` is base setup, `lua/avokad/plugins/` one
  file per plugin or concern, `lua/avokad/utils/` custom modules; `init.lua` loads
  `avokad.plugins.init`, which holds the single `vim.pack.add` plugin list.
- No script may carry a site or machine value as a built-in default. Read it from the
  environment or from system state, or stop and say what is missing.

## How a change must behave

- **Idempotent.** Guard every step (`*_present` / `*_installed` helpers belong to the
  block that needs them), link through `link()` with `system` as the third argument for a
  destination outside `$HOME`, and report `already` instead of acting twice. A second run
  must change nothing.
- **Fail loudly.** Every step reports through `log_info`, `log_ok`, `log_skip`, `log_warn`
  or `log_error` — never a bare `echo`; errors to stderr, non-zero exit, temp files
  cleaned. Never overwrite a path the repo did not create — the one exception is Omarchy's
  untouched stock config, which `link()` moves to `<path>.omarchy-stock` first; a path
  that differs from stock is left alone.
- **Shell-rc edits belong to the owning block**: `append_rc_text` with a marked region,
  `bash -n`-gated, updated in place, destination `rc_default()`. An installer never edits
  an rc file itself.
- **Blocks are sourced exactly once**, when the library loads. Never re-source one inside
  a function; a block that fails to load is recorded in `LOADED_BLOCK_ERRORS` and reported
  by `manifest_validate`, never turned into a `set -e` abort.
- Pins and download URLs are `${VAR:-default}` in `lib.sh`, never inline literals. A block
  carries every platform's name side by side rather than a second list (no Brewfile).
- A step that applies to one platform starts with an `is_macos` or `is_omarchy` guard, logs the skip and
  returns 0. The package manager itself stays a prelude, not a block.
- **Mason tools live in two places on purpose**: the block's `_mason` (installed at
  install time) and `.config/nvim/lua/avokad/plugins/mason.lua` (what the editor keeps).
  Add to both, or the tool appears only after the first launch. `luacheck` is the
  exception — never in Mason, built by Homebrew or LuaRocks and wired in
  `plugins/lint.lua`. `csharpier`, `roslyn-language-server` and `sqls` are also
  not Mason-owned: `dotnet.sh` installs the C# tools and `neovim.sh`
  installs `sqls`.
- Formatters go in `plugins/conform.lua`, linters in `plugins/lint.lua`; the C#
  language server is Roslyn via the `roslyn.nvim` plugin (`plugins/roslyn.lua`,
  loaded only when `roslyn-language-server` is executable). Configs reference
  each other by path, so do not move a link destination without updating what
  reads it.

## Docs

- README = what the repo does and the commands. `docs/<os>.md` = that platform's
  behaviour, requirements, verification and removal. `features/BLUEPRINT.md` = the block
  contract. One fact, one home; link instead of repeating.
- **Never list what gets installed in prose.** `manifest.sh` and `--check` are the answer.
  A doc says what a profile is *for*, what is specific to a platform, and how to verify or
  remove it — not what software is in it.
- Keep a costly trap as a symptom ("`git diff` errors: the pager the config names is
  missing"), not as a package list. How something used to work belongs in git history.
- After a change that alters behaviour, paths or commands, audit `README.md` and every
  file under `docs/`, and **propose** the edits — do not apply documentation changes
  silently.

## Verify

```sh
for f in $(git ls-files '*.sh'); do bash -n "$f" || exit 1; done
shellcheck -x -S warning <changed scripts>
./install-debian.sh --check --profile <each>   # footprints unchanged unless intended;
./install-macos.sh --check                     # a broken block exits 1 with [ERROR]
./install-omarchy.sh --check                   # on Omarchy: the pacman footprint
npx markdownlint-cli2 "**/*.md"                # 0 issues
```

- On an Omarchy host, the two test scripts are the gate: `tests/omarchy-installer.sh`
  (profile resolution, `--check`, stock adoption) and `tests/omarchy-theming.sh` (clean
  Neovim startup, live dark/light palette switch, Starship palette, non-Omarchy fallback).
- `tests/nvim-clipboard.sh` on any host with nvim and tmux: clipboard provider selection
  by environment plus an OSC 52 copy against a tmux server used as a terminal stand-in.
- `tests/os-detect.sh` on any host: the `omarchy` command marks an Omarchy machine
  whatever `/etc/os-release` reports (Arch Linux ARM says `ID=archarm`), and the library
  predicate agrees.
- Also: the `runbook-docs` skill's `check-docs.sh` for relative links, `stylua` (2-space,
  120, `.config/nvim/stylua.toml`) and `luacheck` on Lua, and `--config
  ~/.markdownlint-cli2.jsonc` when the markdown config is not picked up implicitly.
- Prove behaviour, not prose: `--check` resolves a profile without touching the machine,
  so a change to a block or the runner is verified by diffing its output for every profile.

## Reloading a config

- **Neovim** — restart the app; **kitty** the same.
- **tmux** — `prefix + q`. Its plugins live in untracked `.config/tmux/plugins/`, installed
  by the tmux block.
- **keyd** — `sudo keyd reload`. Caps Lock is `overload(capslayer, esc)`: tap for
  Escape, hold for the layer. keyd intercepts keys before XKB, so Hyprland's
  `compose:caps` default is not active.
- **Hyprland** — `*.lua` reloads on save; validate with `hyprctl configerrors`.
