# Neovim config situation report

Audit date: 2026-12-16. Snapshot audited: `~/dotfiles/.config/nvim` (symlinked
to `~/.config/nvim`).

Runtime facts used for this report (verified on this machine / from upstream
docs):

- Neovim `v0.12.7` (`~/.local/bin/nvim`), LazyVim **16.0.3** (commit `855de226`,
  2026-12-08, from `~/.local/share/nvim/lazy/LazyVim`), lazy.nvim plugin lock:
  49 entries.
- Headless load of this exact config: 49 installed plugins, 400 global keymaps
  loaded after `VeryLazy`, **0 duplicate lhs per mode**, effective colorscheme
  `catppuccin-macchiato`.
- Local runtime `vim.pack` docs in Neovim 0.12.7: header reads _"WARNING: It is
  still considered experimental, yet should be stable enough for daily use."_
  (`<runtimedir>/lua/vim/pack.lua`).
- No files in the config were changed for this audit. Only this report was
  added.

---

## 1. Executive summary

The configuration is a **LazyVim 16 setup with 16 local spec files**, plus three
tightly coupled Omarchy-specific mechanisms (theme loader, theme hot-reload,
all-themes list) and one piece of legacy clipboard plumbing. It is in decent
shape mechanically: it loads cleanly, all plugin specs that I checked resolve to
valid options in LazyVim 16 / the plugins' own docs, and there are no global
keymap collisions.

The real problems are **drift and dead weight**, not breakage:

1. **The signature-help story is inverted.** The code now uses Noice's signature
   popup (`enabled = true`, which is also Noice's default) and has
   `lsp_signature.nvim` set to `enabled = false`. The headers of both
   `noice.lua` and `lsp-signature.lua` and `docs/neovim-keymaps.md` all claim
   the opposite ("noice disabled, lsp_signature provides it"). Git history shows
   the switch happened in `875a277` ("Switched from lsp-signature to noice"),
   but the comments and the dead spec file were never cleaned up.
2. **The custom search-and-replace is not literal**, despite the comment and
   docs saying it is. It escapes only `/` and `\`, so `.`, `*`, `[`, `^`, `$`
   etc. are still treated as regex.
3. **Transparency is applied only once at startup.** Changing colorscheme by
   hand (e.g. `<leader>uC`) wipes it (verified: `Normal.bg` becomes `#24273a`);
   it only comes back because the Omarchy hot-reload re-sources the file.
4. **15 colorscheme plugins are installed for one active theme.** `catppuccin`
   and `tokyonight` already come from LazyVim; `all-themes.lua` adds 13 more
   only to feed Omarchy's theme switcher.
5. **Omarchy is referenced in 5 files in the nvim config** (theme path,
   hot-reload, all-themes, dotnet/mise branch, clipboard global/name) and
   several files elsewhere in the dotfiles repo.

---

## 2. Config hierarchy review (task 7)

```
.config/nvim/
├── init.lua                        5 lines: lazy bootstrap + wrap/linebreak/breakindent
├── lazy-lock.json                  49 pinned plugins
├── lazyvim.json                    extras: editor.neo-tree, coding.mini-surround; install_version 8
├── stylua.toml                     spaces, width 2, column 120
├── .gitignore                      LazyVim starter leftovers (tt.*, foo.*, data, *.log, …)
├── LICENSE
├── lua/
│   ├── config/                     options, keymaps, autocmds (empty), lazy, markdown_callout, remote_clipboard
│   └── plugins/                    16 spec files
└── plugin/after/transparency.lua   transparency highlights applied at startup
```

**Verdict:** the layout is the standard LazyVim starter layout and follows
lazy.nvim's "one file per plugin/concern" convention. Against general Neovim
plugin-config best practice it has these deviations:

- **Options are split across two places.** `init.lua` sets `wrap`, `linebreak`,
  `breakindent` _after_ `require("config.lazy")`; all other options live in
  `lua/config/options.lua`. Best practice is to set options before plugins load
  and keep them in one module.
- **`plugin/after/transparency.lua` uses the legacy runtime `plugin/after`
  mechanism.** It runs once during startup. A modern approach is a `lua/` module
  that listens to `ColorScheme` (and optionally `VimEnter`) so it survives
  `:colorscheme` changes. Verified: after a manual colorscheme switch the groups
  are opaque again.
- **Utility code lives in `lua/config/`.** `markdown_callout.lua` and
  `remote_clipboard.lua` are feature modules, not configuration. Putting them
  under `lua/util/` or `lua/features/` (or in `lua/config/` only short
  bootstraps that require them) would separate concerns.
- **Dead/coupled files in `lua/plugins/`.** `lsp-signature.lua` is dead
  (`enabled = false`); `theme.lua`, `all-themes.lua`,
  `omarchy-theme-hotreload.lua` and `plugin/after/transparency.lua` form one
  Omarchy-only subsystem spread over four files.
- **Formatting is inconsistent.** `stylua.toml` says 2-space indent, but
  `all-themes.lua`, `disable-news-alert.lua`, `omarchy-theme-hotreload.lua` and
  `plugin/after/transparency.lua` use tabs.
- **Tool manifests are duplicated outside nvim.** `features/neovim.sh` (in the
  dotfiles repo) carries its own parser + Mason tool lists that mirror
  `lua/plugins/mason.lua` and `treesitter.lua`. Two sources of truth; the
  installer owns bootstrap, the nvim config owns runtime installation — they can
  drift.
- **Stale docs.** `docs/neovim-keymaps.md` describes the old signature provider
  and the "literal" search/replace. Both claims are wrong today.
- **Good things:** `lazy-lock.json` and `lazyvim.json` are committed
  (reproducible), plugin specs are small and single-purpose, and the installer
  already handles multiple profiles without Omarchy.

---

## 3. Full config review (task 1)

| File                                      | What it does                                                                                                                                                                                                                                                   | Notes                                                                                                                                                                                                                                                                               |
| ----------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `init.lua`                                | Bootstraps LazyVim via `require("config.lazy")`; sets `wrap`, `linebreak`, `breakindent` globally.                                                                                                                                                             | Move options into `options.lua`. Global `wrap=true` overrides LazyVim's default `wrap=false` for every filetype (code too), not just markdown.                                                                                                                                      |
| `lua/config/lazy.lua`                     | Clones lazy.nvim if missing, imports `lazyvim.plugins` then `plugins`; `defaults.lazy=false`, `version=false`; update checker on, notify off; disables built-in `gzip`, `tarPlugin`, `tohtml`, `tutor`, `zipPlugin`.                                           | Standard LazyVim starter bootstrap. With `defaults.lazy=false`, every custom spec without its own `lazy`/`event`/`ft`/`cmd` loads at startup — current custom specs all set one, so fine.                                                                                           |
| `lua/config/options.lua`                  | Sets clipboard `""`; `relativenumber=false`; `autoformat=true`; prepends LuaRocks, Mason, mise-shims, dotnet dirs to `PATH`; resolves `DOTNET_ROOT` (`~/.dotnet` or `mise which dotnet`); calls `remote_clipboard.setup()`.                                    | Verified effective after startup: `clipboard=""`, `relativenumber=false`, `wrap=true`. `autoformat=true` duplicates the LazyVim default. The mise branch runs a synchronous `mise which dotnet` at startup on Omarchy machines (skipped here: no dotnet, no mise → 0.05 s startup). |
| `lua/config/keymaps.lua`                  | `jk`; `<leader>y/Y/p/P` to `"+`; `C-h/j/k/l` to tmux-navigator commands; buffer search/replace (`<leader>rr/rc`, normal + visual); calls `markdown_callout.setup()` and maps `<leader>mc`.                                                                     | Contains a regex-escaping bug (section 6). Side effect: `setup()` creates a command from the keymaps file.                                                                                                                                                                          |
| `lua/config/autocmds.lua`                 | Empty (starter comments only).                                                                                                                                                                                                                                 | Fine; could host the ColorScheme transparency hook.                                                                                                                                                                                                                                 |
| `lua/config/markdown_callout.lua`         | Inserts/wraps Markdown callouts (`> [!NOTE]` etc.) using `vim.ui.select`/`vim.ui.input`; defines `:MarkdownCallout`.                                                                                                                                           | Well-structured. Minor edge: `startinsert!` applies to the current window, not necessarily `target_window`, if focus moved during the picker.                                                                                                                                       |
| `lua/config/remote_clipboard.lua`         | On tmux/ssh/herdr, sets `vim.g.clipboard` to a provider that copies via `wl-copy` (if Wayland) **and** OSC 52, and pastes from Wayland clipboard or OSC 52 query.                                                                                              | Linux-only `/proc` walk for the herdr check (fails gracefully elsewhere). Uses the name `OmarchyRemoteClipboard` and global `omarchy_remote_clipboard_osc52` (section 8). `wl-copy` call is synchronous.                                                                            |
| `lua/plugins/all-themes.lua`              | Installs 15 colorscheme plugins (`lazy=true, priority=1000`): bamboo, aether (branch `v3`, name `aether`), hackerman, catppuccin, everforest, flexoki, gruvbox, kanagawa, matteblack, nightfox, rose-pine, ashen, tokyonight, retro-82, lumon.                 | Exists solely so Omarchy's theme hot-reload can switch between any theme without a restart. 13 of these add nothing for a personal setup.                                                                                                                                           |
| `lua/plugins/blink.lua`                   | Disables blink.cmp's auto-shown completion documentation (`completion.documentation.auto_show = false`).                                                                                                                                                       | Valid option (`blink.cmp/doc/configuration/completion.md`).                                                                                                                                                                                                                         |
| `lua/plugins/disable-news-alert.lua`      | Turns off LazyVim/Neovim news popups.                                                                                                                                                                                                                          | Valid (`LazyVim.config` `news` defaults).                                                                                                                                                                                                                                           |
| `lua/plugins/formatting.lua`              | conform.nvim: prettierd for js/jsx/ts/tsx/json/jsonc/css/scss/less/html/markdown/yaml/graphql; csharpier for cs; xmlformatter for xml.                                                                                                                         | Merges with LazyVim defaults (lua→stylua, sh→shfmt). Verified formatter names exist in conform (`csharpier.lua`, `xmlformatter.lua` with command `xmlformat`; `xmlformat` is the deprecated alias).                                                                                 |
| `lua/plugins/linting.lua`                 | nvim-lint: shellcheck for sh/zsh; eslint_d for js/jsx/ts/tsx, htmlhint for html, jsonlint for json, markdownlint-cli2 for markdown (explicit `--config ~/.markdownlint-cli2.jsonc`), luacheck for lua — each guarded by `vim.fn.executable` except shellcheck. | `opts.linters` is a LazyVim extension and works (LazyVim deep-merges into `lint.linters`). `sh`/`zsh` are wired unconditionally. The `--config` path exists on this box (symlink into dotfiles).                                                                                    |
| `lua/plugins/lspconfig.lua`               | nvim-lspconfig: inlay hints excluded for `cs`; `roslyn_ls` enabled only if `dotnet` on PATH; `csharp_ls` disabled; `sqls` enabled only if `~/.local/bin/sqls` exists, `mason=false`, explicit `cmd`.                                                           | Server names and `mason=false` are valid (`nvim-lspconfig/lsp/{roslyn_ls,csharp_ls,sqls}.lua`; LazyVim accepts `mason` in server opts). On this box `dotnet` is absent → roslyn off; sqls binary present → on.                                                                      |
| `lua/plugins/lsp-signature.lua`           | Full config for lsp_signature.nvim (float below cursor, 80% width, `doc_lines=15`, `bind=true`, no `select_signature_key`). **`enabled = false`.**                                                                                                             | Dead code. Options match the repo README (incl. `max_width` as function); `handler_opts.anchor_bias` is not documented in the README (unverified; ignored if unsupported).                                                                                                          |
| `lua/plugins/mason.lua`                   | Extends Mason `ensure_installed` with lemminx, marksman, shellcheck; Node tools when `node` exists; xmlformatter when python can build a venv.                                                                                                                 | **Valid**: LazyVim's mason spec has `opts_extend = { "ensure_installed" }` and installs the merged list (LazyVim 16 `lsp/init.lua` lines ~282–318). Not a no-op.                                                                                                                    |
| `lua/plugins/noice.lua`                   | Monkey-patches Noice's LSP signature formatter to treat plaintext parameter docs as markdown (stops ``` fences leaking into popup); opts `lsp.signature.enabled = true`.                                                                                       | The patch target exists (`noice.lsp.signature.on_signature`), but it is internal API. The header says signature popup is disabled — false; `enabled=true` is also Noice's default, so the opts block is a no-op.                                                                    |
| `lua/plugins/obsidian.lua`                | Opt-in Obsidian integration (`obsidian-nvim/obsidian.nvim` fork): enabled only when `~/.config/obsidian-nvim/workspaces.lua` exists; loads workspaces via `dofile`; `legacy_commands=false`; picker `snacks.picker`; `version="*"`.                            | Verified against the repo README (v3.16.10). Option names valid; `:Obsidian` command still exists as entry point. Currently disabled — no workspaces file on this box. Repo now requires Neovim ≥ 0.12.2 (box: 0.12.7).                                                             |
| `lua/plugins/omarchy-theme-hotreload.lua` | Pseudo-plugin named `theme-hotreload`, `dir=stdpath("config")`. Listens for `User LazyReload`, re-reads `plugins.theme`, unloads the theme plugin's modules, clears highlights, re-applies colorscheme and re-sources `plugin/after/transparency.lua`.         | Entirely Omarchy-coupled and brittle (depends on spec file shape: "first non-LazyVim entry in theme_spec is the theme plugin").                                                                                                                                                     |
| `lua/plugins/render-markdown.lua`         | render-markdown.nvim for markdown buffers; `<leader>um` toggle.                                                                                                                                                                                                | Dependencies match the README (`nvim-mini/mini.icons` standalone). Keymap unique.                                                                                                                                                                                                   |
| `lua/plugins/snacks.lua`                  | Disables scroll animation; picker files/grep include hidden files; select layout height 0.4; `vim.ui.input` row aligned to the select picker.                                                                                                                  | Verified: `input.win.row` accepts a function (`snacks/win.lua` `row? number                                                                                                                                                                                                         | fun(self):number`); custom layouts merge with presets. Select height 0.4 is already the default, so that override is redundant. |
| `lua/plugins/theme.lua`                   | If `~/.local/state/omarchy/current/theme/neovim.lua` exists, returns its spec; otherwise falls back to LazyVim with `colorscheme = "catppuccin-macchiato"`.                                                                                                    | Fallback path is what runs here (no `~/.local/state/omarchy` on this box); active colorscheme is `catppuccin-macchiato`. Catppuccin is already a LazyVim base colorscheme, so the fallback doesn't depend on `all-themes.lua`.                                                      |
| `lua/plugins/tmux-navigator.lua`          | vim-tmux-navigator lazy-loaded on 5 commands; `g:tmux_navigator_no_mappings = true`.                                                                                                                                                                           | Commands exist and fall back to plain window navigation when `$TMUX` is empty. Keymaps live in `config/keymaps.lua`.                                                                                                                                                                |
| `lua/plugins/treesitter.lua`              | Adds `c_sharp` and `sql` parsers to LazyVim's ensure_installed list.                                                                                                                                                                                           | Valid: parser names exist in `nvim-treesitter/parsers.lua`; LazyVim has `opts_extend = { "ensure_installed" }`.                                                                                                                                                                     |
| `plugin/after/transparency.lua`           | Nulls `bg` on Normal/NormalFloat/Pmenu/…, SnacksPicker*, NeoTree*, Notify* groups.                                                                                                                                                                             | Applied at startup only (verified transparent). Not re-applied on `:colorscheme`. `Notify*` groups are stale — `nvim-notify` is not installed (LazyVim 16 uses snacks notifier/Noice).                                                                                              |

---

## 4. Plugin inventory (task 2)

49 installed plugins (from `lazy-lock.json`; matches lazy's effective plugin
list). Attribution: **base** = LazyVim core, **extra** = LazyVim extra,
**custom** = added by this repo.

| Plugin                                    | Source                                 | What it adds                                                                                                                                                            |
| ----------------------------------------- | -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| lazy.nvim                                 | base                                   | Plugin manager: install/update, lockfile, lazy-loading, `:Lazy` UI                                                                                                      |
| LazyVim                                   | base                                   | Config framework: option/keymap defaults, plugin presets, extras, health checks                                                                                         |
| snacks.nvim                               | base                                   | Big UI toolkit: picker (files/grep/buffers/diagnostics/…), dashboard, notifier, input/select, terminal, lazygit, scratch, rename, profiler, scroll                      |
| which-key.nvim                            | base                                   | Popup showing available keymap groups/continuations                                                                                                                     |
| flash.nvim                                | base                                   | Labeled jumps to search matches; treesitter node selection                                                                                                              |
| grug-far.nvim                             | base                                   | Project-wide search & replace UI (ripgrep), `<leader>sr`                                                                                                                |
| todo-comments.nvim                        | base                                   | Highlights and lists TODO/FIXME/HACK comments, `<leader>st`/`sT`                                                                                                        |
| trouble.nvim                              | base                                   | Diagnostics, LSP references/symbols, quickfix/loclist panels, `<leader>xx` etc.                                                                                         |
| gitsigns.nvim                             | base                                   | Git hunk signs, blame, stage/reset/navigate hunks                                                                                                                       |
| persistence.nvim                          | base                                   | Session save/restore, `<leader>qs/ql/qd/qS`                                                                                                                             |
| mini.icons                                | base                                   | Icon provider (filetypes, files, kinds)                                                                                                                                 |
| mini.pairs                                | base                                   | Auto-close brackets/quotes in insert mode                                                                                                                               |
| mini.ai                                   | base                                   | Extended `a`/`i` text objects (arguments, brackets, quotes, …)                                                                                                          |
| mini.surround                             | extra (`coding.mini-surround`)         | Add/delete/replace/find surroundings (`gsa`, `gsd`, `gsr`, …)                                                                                                           |
| bufferline.nvim                           | base                                   | Buffer tab bar with icons, diagnostics, pins, close commands                                                                                                            |
| lualine.nvim                              | base                                   | Statusline (mode, git branch, diagnostics, filetype, path, …)                                                                                                           |
| noice.nvim                                | base                                   | Replaces cmdline, messages, notifications, LSP hover/signature popups                                                                                                   |
| nui.nvim                                  | base                                   | UI layout/popup library; required by Noice                                                                                                                              |
| neo-tree.nvim                             | extra (`editor.neo-tree`)              | File explorer sidebar (filesystem/buffers/git status), `<leader>e`                                                                                                      |
| plenary.nvim                              | base                                   | Lua utility library; required by neo-tree (and other extras)                                                                                                            |
| nvim-treesitter                           | base                                   | Tree-sitter parser install + highlighting/indent/folding                                                                                                                |
| nvim-treesitter-textobjects               | base                                   | Tree-sitter based text objects and node selection                                                                                                                       |
| nvim-ts-autotag                           | base                                   | Auto-closes/renames HTML/XML tags                                                                                                                                       |
| ts-comments.nvim                          | base                                   | Correct comment strings for treesitter languages                                                                                                                        |
| lazydev.nvim                              | base                                   | Lua LSP augmentation for Neovim/plugin development                                                                                                                      |
| blink.cmp                                 | extra (`coding.blink`, auto default)   | Completion engine: LSP, path, snippets, buffer, cmdline                                                                                                                 |
| friendly-snippets                         | extra (blink dependency)               | Snippet collection                                                                                                                                                      |
| conform.nvim                              | base                                   | Formatter runner (on save / `:Format`, `<leader>cf`)                                                                                                                    |
| nvim-lint                                 | base                                   | Async linter runner feeding diagnostics                                                                                                                                 |
| nvim-lspconfig                            | base                                   | LSP server configurations and defaults                                                                                                                                  |
| mason.nvim                                | base                                   | Installs external tools/servers/linters/formatters into a managed bin dir                                                                                               |
| mason-lspconfig.nvim                      | base                                   | Maps LazyVim's `servers` list to Mason packages                                                                                                                         |
| tokyonight.nvim                           | base                                   | Colorscheme (LazyVim default)                                                                                                                                           |
| catppuccin                                | base (also listed in `all-themes.lua`) | Colorscheme; active fallback `catppuccin-macchiato`                                                                                                                     |
| render-markdown.nvim                      | custom                                 | In-buffer Markdown rendering (headings, lists, code blocks, checkboxes), `<leader>um`                                                                                   |
| vim-tmux-navigator                        | custom                                 | `C-hjkl` across Neovim windows into tmux panes                                                                                                                          |
| aether                                    | custom (theme)                         | Colorscheme renderer used by Omarchy 4 generic themes (branch `v3`)                                                                                                     |
| ashen.nvim                                | custom (theme)                         | Colorscheme                                                                                                                                                             |
| bamboo.nvim                               | custom (theme)                         | Colorscheme                                                                                                                                                             |
| everforest-nvim                           | custom (theme)                         | Colorscheme                                                                                                                                                             |
| flexoki-neovim                            | custom (theme)                         | Colorscheme                                                                                                                                                             |
| gruvbox.nvim                              | custom (theme)                         | Colorscheme                                                                                                                                                             |
| hackerman.nvim                            | custom (theme)                         | Colorscheme                                                                                                                                                             |
| kanagawa.nvim                             | custom (theme)                         | Colorscheme                                                                                                                                                             |
| lumon.nvim                                | custom (theme)                         | Colorscheme                                                                                                                                                             |
| matteblack.nvim                           | custom (theme)                         | Colorscheme                                                                                                                                                             |
| nightfox.nvim                             | custom (theme)                         | Colorscheme                                                                                                                                                             |
| retro-82.nvim                             | custom (theme)                         | Colorscheme                                                                                                                                                             |
| rose-pine                                 | custom (theme)                         | Colorscheme                                                                                                                                                             |
| **obsidian.nvim** (not installed)         | custom, disabled                       | Obsidian vault integration: links/completions via `obsidian-ls` LSP, daily notes, templates, pickers. Enabled only when `~/.config/obsidian-nvim/workspaces.lua` exists |
| **lsp_signature.nvim** (not installed)    | custom, disabled                       | Standalone signature-help float with overload list and parameter highlight. `enabled = false`                                                                           |
| **theme-hotreload** (local pseudo-plugin) | custom                                 | Runs the Omarchy `LazyReload` theme reloader; `dir` points at the config dir, no code of its own                                                                        |

---

## 5. Plugins we modified (task 3)

Every local spec and what it changes relative to LazyVim defaults.

| File                            | Plugin               | Our change                                                                                                                                                      | Assessment                                                                                       |
| ------------------------------- | -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `blink.lua`                     | blink.cmp            | `completion.documentation.auto_show = false`                                                                                                                    | Valid; removes the second (bottom) docs popup while typing                                       |
| `disable-news-alert.lua`        | LazyVim              | `news.lazyvim = false`, `news.neovim = false`                                                                                                                   | Valid; no update news popups                                                                     |
| `formatting.lua`                | conform.nvim         | Adds prettierd (js/ts/json/css/html/markdown/yaml/graphql), csharpier (cs), xmlformatter (xml)                                                                  | Valid; merges with LazyVim defaults (stylua/shfmt/fish_indent)                                   |
| `linting.lua`                   | nvim-lint            | Adds shellcheck (sh/zsh), eslint_d (js/ts), htmlhint, jsonlint, markdownlint-cli2 (with explicit `--config`), luacheck; executable-guarded except shellcheck    | Valid; uses LazyVim's `opts.linters` extension correctly                                         |
| `lspconfig.lua`                 | nvim-lspconfig       | `inlay_hints.exclude = { "cs" }`; `roslyn_ls` gated on `dotnet`; `csharp_ls = false`; `sqls` gated on `~/.local/bin/sqls` with `mason=false` and explicit `cmd` | Valid; server names verified in nvim-lspconfig                                                   |
| `lsp-signature.lua`             | lsp_signature.nvim   | Full float config, then `enabled = false`                                                                                                                       | Dead; comments/docs claim it is the active provider (see §6)                                     |
| `mason.lua`                     | mason.nvim           | Extends `ensure_installed`: lemminx, marksman, shellcheck; Node-gated npm tools; python-gated xmlformatter                                                      | Valid via LazyVim's `opts_extend`; installer `features/neovim.sh` duplicates this list           |
| `noice.lua`                     | noice.nvim           | `init` monkey-patch: signatureHelp parameter docs plaintext→markdown; opts `lsp.signature.enabled = true`                                                       | Patch works but touches internal API; opts is a no-op (true is default); header comment is stale |
| `obsidian.lua`                  | obsidian.nvim (fork) | Opt-in via workspaces file; `legacy_commands=false`; picker `snacks.picker`; `version="*"`                                                                      | Valid per upstream README                                                                        |
| `omarchy-theme-hotreload.lua`   | (local)              | Adds `theme-hotreload`, listens `User LazyReload`                                                                                                               | Omarchy-only                                                                                     |
| `render-markdown.lua`           | render-markdown.nvim | `ft = markdown`, `<leader>um` toggle, declares deps                                                                                                             | Valid                                                                                            |
| `snacks.lua`                    | snacks.nvim          | Scroll off; files/grep hidden=true; select layout height; input row alignment                                                                                   | Valid; select-height line redundant (default is 0.4)                                             |
| `theme.lua`                     | LazyVim              | Omarchy staged theme loader, fallback `catppuccin-macchiato`                                                                                                    | Omarchy-only (fallback works)                                                                    |
| `tmux-navigator.lua`            | vim-tmux-navigator   | Lazy on 5 commands; `no_mappings = true`                                                                                                                        | Valid; keymaps in `config/keymaps.lua`                                                           |
| `treesitter.lua`                | nvim-treesitter      | Adds `c_sharp`, `sql` parsers                                                                                                                                   | Valid via `opts_extend`                                                                          |
| `all-themes.lua`                | 15 theme plugins     | All themes preinstalled `lazy=true, priority=1000`                                                                                                              | Omarchy hot-reload dependency; heavily redundant otherwise                                       |
| `config/options.lua`            | LazyVim defaults     | `clipboard=""`, `relativenumber=false`, `autoformat=true`; PATH + DOTNET_ROOT; remote clipboard                                                                 | Verified effective after `VeryLazy` (LazyVim saves/restores clipboard around init)               |
| `config/keymaps.lua`            | —                    | `jk`, `<leader>y/Y/p/P`, tmux nav `C-hjkl`, `<leader>rr/rc`, `<leader>mc`                                                                                       | See §9 and §6 (escape bug)                                                                       |
| `plugin/after/transparency.lua` | —                    | Clears `bg` on listed highlight groups at startup                                                                                                               | Works at startup; lost on colorscheme change                                                     |

---

## 6. Misconfigured plugins — doc-checked (task 4)

For each suspicion, what the repo/docs say and the verdict.

### Confirmed issues

1. **Noice / lsp_signature contradiction (stale config + dead file).**
   - `noice.lua` header: “disable the LSP signature-help popup”. Code:
     `lsp.signature.enabled = true`.
   - Noice default is `lsp.signature.enabled = true`
     (`noice.nvim/lua/noice/config/init.lua`), so the option is a no-op; Noice's
     signature popup **is active**.
   - `lsp-signature.lua` has `enabled = false`; plugin not installed.
   - `git log` shows
     `875a277 Sep 27 2026 "Neovim config - Switched from lsp-signature to noice"`
     flipping `enabled` from `false` to `true`, without removing the old
     file/comments.
   - Fix: delete `lsp-signature.lua`, fix both headers, update
     `docs/neovim-keymaps.md`, and decide which signature UI you actually want.
   - Risk: the plaintext→markdown workaround hooks internal
     `noice.lsp.signature.on_signature`; it works now but can break on Noice
     updates.

2. **Search & replace is not literal.** `keymaps.lua` `search_replace()` uses
   `vim.fn.escape(search, "/\\")`, which escapes only `/` and `\`. Regex
   metacharacters (`. * [ ] ^ $`) are still interpreted, contradicting the
   comment and `docs/neovim-keymaps.md`. Example: replacing `a.b` also matches
   `axb`. Fix: prefix the pattern with `\V` (very nomagic) and keep escaping `\`
   and `/`, or escape the full set `\ / . * [ ] ^ $ ~`.

3. **Transparency does not survive a colorscheme change.**
   `plugin/after/transparency.lua` runs once at startup (verified
   `Normal.bg = nil`). After `:colorscheme catppuccin-macchiato`,
   `Normal.bg = #24273a` (verified). Only the Omarchy hot-reload re-sources it.
   `Notify*` groups in the list are dead: `nvim-notify` is not installed in
   LazyVim 16.

4. **Omarchy path assumption in `theme.lua`** is written against
   `~/.local/state/omarchy/...` only. On this box that path doesn't exist; the
   fallback path runs. Not broken, but it is the coupling you want to remove.

### Verified OK (no change needed)

| Suspicion                                     | Doc/source check                                                                                                                                                                                     | Verdict                                                                                      |
| --------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| `mason.lua` `ensure_installed` ignored?       | LazyVim 16 `lsp/init.lua`: mason spec has `opts_extend = { "ensure_installed" }`, config installs every entry                                                                                        | **OK** — valid, merged with stylua/shfmt                                                     |
| `formatting.lua` `xmlformatter` wrong name?   | `conform.nvim/lua/conform/formatters/xmlformatter.lua` exists (command `xmlformat`); `xmlformat.lua` is its deprecated alias; `csharpier.lua` exists                                                 | **OK**                                                                                       |
| `linting.lua` `opts.linters` unread?          | LazyVim `plugins/linting.lua` deep-merges `opts.linters` into `lint.linters` and assigns `linters_by_ft`; nvim-lint `markdownlint-cli2` default args `{"-"}` replaced with `{"--config", path, "-"}` | **OK**                                                                                       |
| `blink.lua` option wrong?                     | `blink.cmp/doc/configuration/completion.md` documents `completion.documentation.auto_show`                                                                                                           | **OK**                                                                                       |
| `treesitter.lua` parser names?                | `nvim-treesitter/lua/nvim-treesitter/parsers.lua` has `c_sharp` (155) and `sql` (1857); LazyVim `opts_extend` merges ensure_installed                                                                | **OK**                                                                                       |
| `lspconfig.lua` server/options?               | `nvim-lspconfig/lsp/{roslyn_ls,csharp_ls,sqls}.lua` exist; LazyVim docs alias allows `mason=false`; `false` disables                                                                                 | **OK**                                                                                       |
| `obsidian.lua` picker & commands?             | upstream README (v3.16.10): `picker = { name = "snacks.picker" }`, `legacy_commands = false`, `:Obsidian` entry point; min Neovim 0.12.2                                                             | **OK** (needs 0.12.2+; box 0.12.7)                                                           |
| `render-markdown.lua` deps?                   | README: `dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.icons' }`                                                                                                               | **OK**                                                                                       |
| `tmux-navigator.lua` commands?                | plugin defines `TmuxNavigate*` commands; when `$TMUX` empty they call `VimNavigate`                                                                                                                  | **OK** (minor: README maps use `<cmd><C-U>...`; ours omits `<C-U>`, harmless without ranges) |
| `snacks.lua` row function / layout override?  | `snacks/win.lua`: `row? number\|fun(self):number`; picker `M.layout` merges custom layout with preset; select preset already height 0.4                                                              | **OK** (layout height line redundant)                                                        |
| `lsp_signature` config options if re-enabled? | README documents `max_width` as function, `doc_lines`, `bind`, `floating_window_off_y`, `select_signature_key = nil`; `handler_opts.anchor_bias` is undocumented                                     | **OK except `anchor_bias` (unverified)**                                                     |
| `theme.lua` fallback colorscheme?             | catppuccin is a LazyVim base colorscheme (`LazyVim/lua/lazyvim/plugins/colorscheme.lua`); active colorscheme = `catppuccin-macchiato`                                                                | **OK**                                                                                       |

---

## 7. Redundant / overlapping plugins (task 5)

| Group                                 | Overlap                                                                                                               | Recommendation                                                                                                 |
| ------------------------------------- | --------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| Colorschemes (15)                     | tokyonight + catppuccin come with LazyVim; 13 more via `all-themes.lua`. One is active                                | Keep **one** theme (catppuccin or whatever you pick). Drop `all-themes.lua` + the Omarchy loader               |
| Signature help                        | `lsp_signature.nvim` (disabled) vs Noice's signature view (active) vs Blink's experimental signature                  | One provider. Noice's is the current one; delete the dead spec                                                 |
| Notifications/messages                | `noice.nvim` (cmdline/messages/popup) + `snacks.notifier` (LazyVim's `vim.notify` target). No `nvim-notify` installed | LazyVim wires them together; from scratch pick one notification layer                                          |
| Diagnostics lists                     | `trouble.nvim` (`<leader>xx/xX/cs/cS`) vs Snacks picker diagnostics (`<leader>sd/sD/ss`)                              | Same data in two UIs. Pick one as primary; keeping both is fine if you use both                                |
| Search & replace                      | custom `<leader>rr/rc` (current buffer, literal-ish) vs `grug-far.nvim` `<leader>sr` (project-wide regex)             | Not duplicates in scope, but similar intent. If you keep both, fix the literal bug and document the difference |
| Text objects                          | `mini.ai` (built-in objects, args) vs `nvim-treesitter-textobjects` (function/class/parameter nodes)                  | Complementary but overlapping; can trim one in a minimal config                                                |
| `plenary.nvim`                        | Base LazyVim dependency, pulled in for neo-tree etc.                                                                  | Only keep if a plugin you keep depends on it                                                                   |
| `bufferline.nvim` vs `lualine.nvim`   | Buffer bar vs statusline — different surfaces                                                                         | Not redundant                                                                                                  |
| `persistence.nvim` vs picker sessions | Session restore vs snack picker                                                                                       | Not redundant                                                                                                  |

---

## 8. Omarchy references (task 8) — detachment map

Inside `.config/nvim` (complete `grep -rni omarchy` plus files coupled by
behavior):

| Location                                                                                                               | What it does                                                                                                       | Detach action                                                                                                  |
| ---------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------- |
| `lua/plugins/theme.lua:1-28` (path at :17)                                                                             | Loads `~/.local/state/omarchy/current/theme/neovim.lua` if present; else fallback LazyVim + `catppuccin-macchiato` | Replace with one explicit colorscheme spec                                                                     |
| `lua/plugins/omarchy-theme-hotreload.lua` (whole file; `User LazyReload` at :10-11; transparency source at :8, :78-90) | Pseudo-plugin reloading theme module/plugin/colorscheme on Omarchy theme switch                                    | Delete; no replacement needed unless you want live theme reload                                                |
| `lua/plugins/all-themes.lua:1-94` (comments :5-19 reference Omarchy 4 template; 15 theme specs)                        | Pre-installs every theme so the hot-reload can switch offline                                                      | Keep only the theme(s) you actually use                                                                        |
| `lua/config/options.lua:28-34`                                                                                         | Adds `~/.local/share/mise/shims` to PATH; comment says Omarchy provides Node via mise                              | Generic mise logic — keep if you use mise anywhere, reword comment; gate on directory existence (already done) |
| `lua/config/options.lua:36-67` (esp. :52-67)                                                                           | `DOTNET_ROOT` resolution: `~/.dotnet` first, else `mise which dotnet` (Omarchy branch)                             | Make portable dotnet discovery, or drop if .NET is not needed; avoid synchronous `mise` call at startup        |
| `lua/config/remote_clipboard.lua:69`                                                                                   | `vim.g.omarchy_remote_clipboard_osc52` opt-out flag                                                                | Rename generic (e.g. `vim.g.remote_clipboard_osc52`)                                                           |
| `lua/config/remote_clipboard.lua:92`                                                                                   | Clipboard provider name `"OmarchyRemoteClipboard"`                                                                 | Rename generic                                                                                                 |
| `plugin/after/transparency.lua`                                                                                        | No literal "omarchy", but sourced only by the hot-reload path                                                      | Reimplement as `ColorScheme` autocmd if kept                                                                   |

Elsewhere in the same dotfiles repo (not nvim, for awareness when detaching the
whole repo):

- `.config/hypr/hyprland.lua:3-14` — `OMARCHY_PATH` bootstrap,
  `require("default.hypr.omarchy")`.
- `.config/hypr/bindings.lua` — Omarchy default binding docs/examples
  (`omarchy-menu`, `omarchy-shell`, `omarchy-capture-screenshot`).
- `.config/hypr/input.lua:2`, `monitors.lua:4-5`, `looknfeel.lua:1` — Omarchy
  comments/variable names.
- `.config/tmux/tmux.conf:8` — `omarchy-menu-tmux-keybindings` popup binding.

---

## 9. Keymaps: conflicts and gaps (task 9)

### Method

Loaded the full config headless, fired `User VeryLazy`, dumped all global maps
for modes `n x i c t o s`: **400 maps** (n=258, x=65, o=30, i=25, c=12, s=8,
t=2). Duplicate-lhs check per mode: **0 collisions**. Buffer-local maps
(LSP-on-attach, gitsigns hunks, neo-tree window) are attached per buffer and not
in that count; LazyVim's attach-time `keys` cover `<leader>ca`, `<leader>cr`,
`<leader>co`, `<leader>cA`, `<leader>cc/cC/cR`, `<leader>cl`, `gd/gr/gI/gy/gD`,
`K/gK`, insert `<C-k>`, `]]/[[`, and conditional `<leader>ss/sS`
(document/workspace symbols).

### Custom keymaps

| Key                        | Mode | Action                                   | Conflict?                                                                     |
| -------------------------- | ---- | ---------------------------------------- | ----------------------------------------------------------------------------- |
| `jk`                       | i    | Exit insert mode                         | No; caveat: typing literal "jk" in insert triggers it                         |
| `<leader>y`, `<leader>Y`   | n, x | Yank to/with system clipboard            | No LazyVim map at these lhs                                                   |
| `<leader>p`, `<leader>P`   | n, x | Paste from system clipboard              | No                                                                            |
| `<C-h/j/k/l>`              | n    | Tmux-aware window navigation             | Replaces LazyVim's `<C-w>h/j/k/l` maps (intentional); works without tmux      |
| `<leader>rr`, `<leader>rc` | n, x | Buffer search & replace (literal intent) | No collision; overlaps purpose with `<leader>sr` (grug-far); regex-escape bug |
| `<leader>mc`               | n, x | Insert/wrap Markdown callout             | No; `<leader>m` unused by LazyVim                                             |
| `<leader>um`               | n    | Toggle render-markdown                   | No; `<leader>u` group has no `um`                                             |

### Gaps worth fixing

1. **Terminal-mode `C-h/j/k/l` is gone.** `tmux_navigator_no_mappings = true`
   removes the plugin's `tnoremap`s, and `config/keymaps.lua` binds only mode
   `"n"`. In a terminal buffer, or when the plugin defines `tnoremap` only if
   mappings weren't disabled, pane navigation stops at that split. Add
   `mode = { "n", "t" }` mappings (with `<C-\><C-n>` prefix for terminal mode)
   if you navigate from terminal windows.
2. **Keymap syntax detail:** vim-tmux-navigator's README uses
   `<cmd><C-U>TmuxNavigateLeft<cr>`; ours omit `<C-U>`. Harmless unless a
   range/count is pending (rare).
3. **Do not lose these when dropping LazyVim.** The defaults you rely on today
   are attached outside your files. Must-port list for a clean config:
   - LSP attach: `gd`, `gr`, `gI`, `gy`, `gD`, `K`, `gK`, `<C-k>` (insert),
     `<leader>ca`, `<leader>cr`, `<leader>co`, `<leader>cA`, `<leader>cc/cC/cR`,
     `<leader>cl`, `]]`, `[[`, `<leader>ss/sS`.
   - Diagnostics: `]d/[d`, `]e/[e`, `]w/[w`, `<leader>cd`.
   - Files/search/buffers/windows/tabs/git/terminal/session/toggle groups
     (`<leader>f*`, `s*`, `b*`, `w*`, `<leader><tab>*`, `g*`, `u*`, `qq`,
     `<C-s>`, `<C-/>`).
4. **Pickers' `vim.ui.select`/`input` alignment** depends on snacks; if you
   replace snacks keep the UI primitives or accept plain `vim.ui` prompts.
5. **Stale reference:** `docs/neovim-keymaps.md` claims lsp_signature is the
   signature provider and search/replace is literal — both false; update after
   cleanup.

---

## 10. What to keep for a from-scratch rewrite

Ranked by what this config actually depends on:

**Core (your own files depend on it or you clearly use it):**

- LSP stack: `nvim-lspconfig`, `mason.nvim` + `mason-lspconfig.nvim`,
  `conform.nvim`, `nvim-lint`
- Completion: `blink.cmp` (+ `friendly-snippets`), with
  `completion.documentation.auto_show = false`
- Syntax: `nvim-treesitter` (+ textobjects, `nvim-ts-autotag` if editing
  HTML/XML, `ts-comments.nvim` optional)
- UI/picker: `snacks.nvim` (picker + input/select + notifier); `which-key.nvim`;
  one statusline; optionally `bufferline`/`lualine`/`noice`
- Editing: `mini.surround`, `mini.ai`, `mini.pairs`, `mini.icons`,
  `gitsigns.nvim`, `flash.nvim` (optional), `todo-comments` (optional),
  `trouble.nvim` (or Snacks picker diagnostics instead)
- Your custom features: markdown callout module, remote clipboard module,
  tmux-navigator, render-markdown, obsidian (opt-in), custom keymaps (after
  fixing literal escaping)
- One colorscheme plugin (catppuccin already the fallback; pick one and pin it)

**Drop candidates:** 13 of 15 colorschemes, `all-themes.lua`, `theme.lua`
(Omarchy loader), `omarchy-theme-hotreload.lua`, `lsp-signature.lua`, duplicate
`mason.lua` list in `features/neovim.sh` (or make one derive from the other),
`plugin/after/transparency.lua` as a startup-only file (move to ColorScheme
autocmd if you keep the look).

**On the built-in plugin manager (`vim.pack`), grounded on this machine:**

- Neovim `v0.12.7` ships `vim.pack`; its own doc header still says **"WARNING:
  It is still considered experimental, yet should be stable enough for daily
  use."**
- It manages plugins under `site/pack/core/opt` of the data dir, tracks them in
  `$XDG_CONFIG_HOME/nvim/nvim-pack-lock.json`, supports
  `vim.pack.add({ src = ..., version = ..., name = ... })` and
  `vim.pack.update()` with a confirm/diff UI.
- It has no declarative lazy-loading/event triggers like lazy.nvim:
  `vim.pack.add(..., { load = false | function })` lets you load on demand
  yourself (`:packadd` / custom loader). Plan for writing a small loader if you
  want lazy loading, or accept eager loading (fine with a small plugin count).
- Given your goal (own config, fewer plugins), `vim.pack` is viable; the
  trade-off is losing lazy.nvim's automatic dependency resolution, event-based
  lazy specs, build hooks, and `:Lazy` management UI.

---

## 11. Neovim 0.13.0 review (2026-12-16)

Tested this exact config against the real **Neovim v0.13.0** release binary (tag
`16d7f01`, released 2026-12-09) in an isolated `XDG_DATA_HOME` /
`XDG_STATE_HOME` / `XDG_CACHE_HOME` sandbox that reuses the installed lazy
plugins read-only. **No config modifications were needed.**

Verified on 0.13.0:

- Startup is clean: `v:errmsg` empty, `:messages` empty, colorscheme resolves to
  `catppuccin-macchiato`, 50 plugins in the effective graph.
- All 50 plugins load without error via `:Lazy! load all` (0 not loaded).
- All 26 tree-sitter parser `.so` files load (ABI compatible).
- `vim.ui.clipboard.osc52` still exposes `copy`/`paste` (remote clipboard module
  path OK); `vim.fn.getregion` exists (markdown callout module OK).
- `lua_ls` attaches on a Lua buffer; LSP events/messages clean. `nvim-lspconfig`
  server configs (`lua_ls`, `roslyn_ls`, `sqls`, `marksman`, `lemminx`, `cssls`,
  `html`, `jsonls`, `bashls`) are registered.
- Smoke-tested conform (stylua format), nvim-lint (shellcheck), render-markdown
  enable, blink.cmp load, and a real tmux TUI session (lualine/bufferline
  render, LSP workspace loading) — no errors under 0.13.
- Keymaps: 403 global maps after `VeryLazy`, **0 duplicate lhs per mode**.
- `:checkhealth` has no config errors; remaining warnings are environment or
  optional features (no `csharpier`/`fish_indent` on this box, render-markdown
  latex support expects a `latex` parser + `utftex`, headless/no-clipboard
  provider warnings in the sandbox).
- LazyVim 16.0.3 already carries the 0.13 fixes (`vim.hl.hl_op` yank path gated
  on `has("nvim-0.13")`, new Neovim URI API fallback). Locked commits for snacks
  (Dec 11), neo-tree (Dec 12), nvim-treesitter (Dec 12), conform / nvim-lint
  (Dec 13), nvim-lspconfig (Dec 14) landed after the 0.13 release; no newer
  upstream commits exist for the other locked plugins where checked.
- Deprecated-but-not-removed APIs still referenced by some plugins (`vim.uri_*`
  aliases in snacks/trouble/nvim-lint, `nvim_win_set_height/ width` in
  blink/snacks, `get_captures_at_pos` in snacks) work without emitting
  deprecation warnings in these paths.

0.13 behavior changes worth knowing (no code change applied):

- **`<C-l>` now has a default 0.13 mapping** (`:help CTRL-L-default`) that
  clears multicursors, clears hlsearch, runs `diffupdate` and redraws. Our
  tmux-navigator mapping (`lua/config/keymaps.lua:21`) overrides it, as
  LazyVim's default did; the upstream LazyVim issue (#7265) was closed
  `wontfix`. If multicursor (`Q`) is ever used, clear it with a guarded mapping
  or
  `nvim_buf_clear_namespace(0, nvim_create_namespace( "nvim.multicursor"), 0, -1)`;
  currently nothing breaks because the config never used `<C-l>` for redraw.
- **`Q` / visual `Q`** now add multicursors instead of replaying the last
  recorded register; old behavior is a documented mapping snippet in
  `:help news`. Config does not map `Q`.
- **`ZR`** now restarts Nvim (`:restart` preserves the session), `q=` toggles
  multicursor follow mode, `gQ` restores cleared cursors.
- **`vim.pack` in 0.13.** The `"experimental"` warning is gone from the runtime
  `lua/vim/pack.lua` header. 0.13 also adds plugin manifests (`pkg.json`,
  `:help vim.pack-manifest`), `:packupdate` / `:packdel`, and `'packlockfile'`.
  This supersedes the 0.12.7 `vim.pack` note in section 10 if the rewrite
  targets 0.13.
- `stdpath("log")` moved under `stdpath("state")/logs`; removed `BufModifiedSet`
  (neo-tree already has a compat check), `vim.opt` chaining dropped, and the LSP
  `cmd` array now defaults its cwd to `root_dir` — none of these break this
  config.
