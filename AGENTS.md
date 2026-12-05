# AGENTS.md

Editing rules for this dotfiles repo. Configs in `.config/` and `etc/` are
symlinked onto the user's machines by the installers, so edits there are live — and
edits here must stay valid on every supported OS (macOS, Ubuntu/Debian, Raspberry Pi
OS Trixie). `.config/hypr` and `etc/keyd/default.conf` are tracked as live configs for
machines that already run Hyprland and keyd; nothing in this repo installs or links
them. No test suite or CI exists: run the checks under "Verify before finishing".

## Working rules

- Only edit files tracked in git. Never add or edit inside ignored ranges
  (`.config/nvim/lazy-lock.json`, `.config/tmux/plugins/`, `tt.*`/`foo.*`,
  `.DS_Store`) — they are per-machine state.
- NEVER add sensitive or user-identifying content: credentials, keys,
  tokens, auth state, personal account/host names, IPs, or absolute home
  paths. Use `~`/placeholders; keep real secrets in gitignored env or
  credential stores.
- Comments must concern only the file they are in (that code's what/why) —
  never what other files do or repo layout. State real cross-file
  dependencies inline only.
- Keep this file rules-only; do not add repo description here.

## Verify before finishing

- Every changed or added `*.sh` must pass `bash -n`:

  ```sh
  for f in $(git ls-files '*.sh'); do bash -n "$f" || exit 1; done
  ```

- Lint each changed file with the tool that config uses, when installed:
  `shellcheck` on `*.sh`; `luacheck` + `stylua` (2-space, 120 —
  `.config/nvim/stylua.toml`) on `.config/nvim` Lua; `markdownlint-cli2
  --config ~/.markdownlint-cli2.jsonc` + Prettier (`.prettierrc.json`) on
  Markdown.
- For config edits, tell the user the reload step
  (`sudo keyd reload`; `hyprctl reload` + `configerrors`).
- A new or changed feature block must satisfy `features/BLUEPRINT.md`:
  `bash -n` and `shellcheck -x` on the file, and `<installer> --check` showing
  the counts you expect.
- After every change, audit the documentation for anything the change makes
  stale or should mention: check `README.md` and every file under `docs/`
  against the change just made. If the change adds, removes, or modifies
  behavior, tooling, files, or paths that any doc describes — or that any doc
  should newly describe — propose concrete doc edits to the user (do not
  apply them silently). Update the docs only after the user approves the
  proposed changes.

## Installers and the library

- Put per-OS logic in `install-*.sh`; keep `install.sh` a thin OS dispatcher.
- Shared logic lives under `lib/`, one concern per file — `log`, `shell`, `links`,
  `packages`, `manifest`, `validate`, `rc`, `runner`. `lib.sh` holds only the
  version pins and the source list and defines nothing: a new shared function goes
  in the file whose concern it is, never appended to `lib.sh`, and block logic
  never lands in `lib/` at all.
- An installer entry point names its default profile and, only when its package
  manager cannot install itself, defines `installer_prelude`; the flag loop,
  profile validation, architecture probe and phases all live in `installer_main`
  in `lib.sh`. Never copy that loop into a second entry point.
- The package phase is a hook too: `apply_profile` calls `install_packages`, which
  each installer defines next to its package manager. `lib.sh` must never branch on
  the platform to choose one — a second manager is then a second installer, not an
  edit to the runner.
- Feature-specific logic belongs to its block: one file per tool or feature in
  `features/`, listed in `manifest.sh`, using the keys documented in
  `features/BLUEPRINT.md`. Never add a package list, an install path or a
  shell-rc edit to an `install-*.sh` or to `lib/`.
- Scripts must be robust and fail safe — they run on the user's machine with
  possible `sudo`, so a bug in one must not break the machine or leave it
  half-configured. Follow the established per-role shape (each `install-*.sh`
  sources `lib.sh` after computing `DOTFILES_DIR`; files that don't source it
  are meant to be standalone or invoked as libraries). Always fail loudly on
  trouble rather than continuing silently past an error.
- Idempotency is mandatory: reuse the `*_present()`/`*_installed()` guards and
  symlink via `link()` — passing `system` as the third argument for a destination
  outside `$HOME`, which routes every probe and write through `sudo`. Never
  overwrite a locally edited file. Report every step through the shared loggers (`log_info`/`log_ok`/`log_skip`/`log_warn`/
  `log_error`), never a bare `echo`; errors to stderr, exit non-zero, clean up
  temp files.
- Keep version pins and download URLs overridable rather than inline
  literals, and in one obvious place per script (the pins in `lib.sh` for the
  installers; top-of-file defaults for standalone `setup-*.sh`).
- Shell-rc edits belong to the block that owns the tool: a step that pipes its
  content into `append_rc_text` (marked region, `bash -n` checked, updated in
  place), defaulting its destination to `rc_default()` so the snippet follows the
  platform's shell. An installer never edits an rc file itself.
- Blocks carry every platform's package name side by side (`_apt`, `_brew`,
  `_cask`) and the platform picks the set; never translate names through a
  shared table and never keep a second package list (a Brewfile) beside them. A
  step that only applies to one platform starts with an `is_macos` guard, logs
  the skip, and returns 0.
- The package manager itself is a prelude in `install-*.sh`, never a block: a
  block's packages depend on it, and steps run after the package phase.

## Neovim config (`.config/nvim/`)

- `lua/config/` = base setup; `lua/plugins/` = one file per plugin/concern,
  registered via LazyVim `import = "plugins"`.
- Fresh-machine tools go in `ensure_installed` of `lua/plugins/mason.lua` —
  except `luacheck` (Mason-incompatible with Lua 5.5; install via
  Homebrew/LuaRocks, wire as the `lua` linter in `linting.lua`).
- Formatters in `formatting.lua`, linters in `linting.lua`.
- C# uses `roslyn_ls` (LazyVim installs/runs it via Mason); never
  `csharp-ls`.
- Invoke `markdownlint-cli2` with an explicit `--config
  ~/.markdownlint-cli2.jsonc`.

## App configs

- keyd: edit `etc/keyd/default.conf`, then `sudo keyd reload`. Caps Lock is a
  pure Fn layer (`layer(fn)`) that never emits the Caps Lock keycode, so
  Hyprland's `compose:caps` default is unaffected.
- Hyprland `.config/hypr/*.lua` auto-reloads on save; validate with
  `hyprctl configerrors`.
- `.config/tmux/tmux.conf` expects untracked TPM at
  `~/.config/tmux/plugins/tpm` (created by `install_tpm`).
- Keep the symlink targets of `.config/kitty`, `.config/starship.toml`, and
  `.config/nvim` stable — prompts, PATH, and lint configs reference them.
