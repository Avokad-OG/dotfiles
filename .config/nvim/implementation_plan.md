# Neovim Config — Implementation Plan

Decision record: `plan.md`. Working rules: `AGENTS.md`.
Starts from a **clean slate**: an empty `.config/nvim` directory. No previous
config or runtime is assumed. If the directory already contains files, save or
remove them before starting this plan.

Scope: `~/dotfiles/.config/nvim` only. Installers stay untouched. Edit live,
reload with `:restart`.

After every change, report to the user: what changed, which files, and a short
checklist of manual tests for them to run. Leave the changes unstaged for their
review; do not commit until they confirm the changes are OK to go, and wait for
their confirmation before starting the next step.

Every config change must also be recorded in this plan (target layout, relevant
step recipe, and the Change log at the bottom) so the plan remains a complete
trace of the intended configuration and can be rebuilt from scratch.

## Target layout

```text
.config/nvim/
  init.lua
  AGENTS.md
  keymaps.md                 <- keymap cheatsheet (website source)
  stylua.toml
  after/lsp/
    bashls.lua  cssls.lua  html.lua     jsonls.lua  lemminx.lua
    lua_ls.lua  marksman.lua roslyn.lua sqls.lua
  lua/avokad/
    config/options.lua
    config/keymaps.lua
    config/autocmds.lua
    config/commands.lua
    utils/search_replace.lua
    utils/markdown_callout.lua
    utils/search_count.lua   <- floating search-count badge next to focused match
    utils/theme.lua          <- persist/restore picked colorscheme
    utils/omarchy.lua        <- Omarchy palette bridge (palette file + live switch)
    plugins/init.lua         <- single vim.pack.add() + requires
    plugins/<name>.lua       <- one per plugin, dot-free filenames
    plugins/themes.lua       <- all colorscheme configs grouped (exception)
```

- Ignore rules live in the single repository-root `.gitignore` (grouped by
  app): `.config/nvim/nvim-pack-lock.json` and `.config/nvim/lazy-lock.json`;
  no nested `.config/nvim/.gitignore`.
- `init.lua` loads: `vim.loader` → `avokad.config.options` →
`avokad.config.keymaps` → `avokad.config.autocmds` →
`avokad.config.commands` → `avokad.plugins.init`.

## Prerequisite check (installer-owned; do not install here)

Assume present and verify with `command -v`: `git`, `curl`/`wget`, `unzip`,
`tar`, `gzip`, `node` + `npm`, `dotnet` (optional; absence only disables
`roslyn-language-server`/csharpier), `go` (sqls), `python3` with venv/pip, `gcc`/`cc` + `make`,
`ripgrep`, `fd`, `lazygit`, Nerd Font. Mason will install `tree-sitter-cli`
for nvim-treesitter; record that in the prerequisite notes. Missing runtimes
must degrade gracefully (LSP simply not start; no startup error).

## Plugin sources (vim.pack.add list)

- UI/editing: `folke/snacks.nvim`, `MunifTanjim/nui.nvim`,
  `folke/noice.nvim`, `folke/which-key.nvim`,
  `nvim-lualine/lualine.nvim`, `folke/persistence.nvim`, `folke/flash.nvim`,
  `nvim-mini/mini.ai`, `nvim-mini/mini.surround`, `nvim-mini/mini.pairs`,
  `nvim-mini/mini.diff`, `nvim-mini/mini.move`, `nvim-mini/mini.splitjoin`,
  `nvim-mini/mini.icons`
- themes: `catppuccin/nvim` (name `catppuccin`), `folke/tokyonight.nvim`,
  `craftzdog/solarized-osaka.nvim`, `nvim-mini/mini.base16`
- LSP/tooling: `mason-org/mason.nvim`,
  `WhoIsSethDaniel/mason-tool-installer.nvim`, `neovim/nvim-lspconfig`,
  `seblyng/roslyn.nvim`, `stevearc/conform.nvim`, `mfussenegger/nvim-lint`,
  `nvim-treesitter/nvim-treesitter` (main branch)
- completion: `saghen/blink.cmp`, `rafamadriz/friendly-snippets`
- markdown: `MeanderingProgrammer/render-markdown.nvim`

No version pins except `blink.cmp` on branch `v1` (its `main` is the breaking
v2 under development); lockfile is gitignored.

## Step 0 — Rules, ignore, cheatsheet skeleton

- Create `AGENTS.md` with the config working rules (terse bullets).
- Add `.config/nvim/nvim-pack-lock.json` and `.config/nvim/lazy-lock.json` to
  the single repository-root `.gitignore` (grouped under Neovim); do not add a
  nested config `.gitignore`.
- Create `keymaps.md` skeleton: title, legend, sections `Basic keymaps`,
  `Plugin keymaps`, `Neovim built-in keymaps`, `Unmapped actions`; website-ready
  Markdown (heading + list/table rows usable by a site generator).
- Commit: `nvim: add agents rules, lockfile ignores, keymap cheatsheet`.

## Step 1 — Base config and utils (no plugins yet)

- Start from an empty config directory (only `stylua.toml`, `AGENTS.md`,
  `keymaps.md` present; ignore rules live in the repository-root `.gitignore`);
  create everything below.
- Create `lua/avokad/config/options.lua`:
  - `vim.g.mapleader = " "`
  - `vim.o.clipboard = ""`; `require("avokad.utils.remote_clipboard").setup()`
    (OSC 52 when headless or over SSH; see Change log)
  - `relativenumber = true`, `number = true`
  - `wrap = true`, `linebreak = true`, `breakindent = true`
  - `expandtab = true`, `tabstop = 2`, `shiftwidth = 2`, `softtabstop = 0`
  - `mouse = "a"`, `swapfile = false`, `writebackup = false`
  - `winborder = "rounded"`, `title = true`
  - `showmatch = true`, `matchtime = 2`, `ttimeoutlen = 0`
  - `scrolloff = 10`
  - `wildignore = "*/node_modules/*,*.o,*.obj,*.pyc,*.class,*.jar"`
  - `path:append("**")`, `iskeyword:append("-")`
  - `undofile = true` (default `undodir`)
  - `cmdheight = 0`, `laststatus = 3`
  - `pumheight = 10`, `pumblend = 10`
  - `ignorecase = true`, `smartcase = true`
  - `splitbelow = true`, `splitright = true`, `signcolumn = "yes"`
  - optional .NET helper: if `~/.dotnet/dotnet` is executable, set
    `DOTNET_ROOT=~/.dotnet` and prepend it to PATH; do nothing when absent.
- Create `lua/avokad/utils/search_replace.lua`: normal/visual
  `<leader>rr`/`<leader>rc`; prompt via `vim.ui.input`; treat search input
  literally — escape every Vim regex meta-character in search
  (`\ / . * [ ] ^ $ ~`) and replacement (`\ / & ~`), keep newline → `\n`;
  visual mode prefills from selection with `vim.fn.getregion`.
- Create `lua/avokad/utils/markdown_callout.lua`: callout types list, normal
  insert and visual wrap, `vim.ui.select`/`vim.ui.input`, `:MarkdownCallout`
  command.
- Create `lua/avokad/utils/theme.lua`: persist the active colorscheme in
  `vim.fn.stdpath("state") .. "/colorscheme"` via a `ColorScheme` autocmd
  (mkdir parent first), and expose `apply()` that reads the file (trimmed) and
  runs `pcall(vim.cmd.colorscheme, name)`. `apply()` is called from
  `lua/avokad/plugins/init.lua` after plugin configs load, so a picked theme
  survives every new session; invalid/missing file falls back to the default
  colorscheme.
- Create `lua/avokad/utils/remote_clipboard.lua`: `setup()` sets
  `vim.g.clipboard = "osc52"` when there is no local clipboard — Linux with no
  `DISPLAY`/`WAYLAND_DISPLAY` or any SSH session (`SSH_CONNECTION`/`SSH_TTY`),
  unless `$TMUX` with tmux installed provides its own provider.
- Create `lua/avokad/config/keymaps.lua`: `jk` insert → `<Esc>`;
  `<leader>y`/`<leader>Y`/`<leader>p`/`<leader>P` normal+visual → `"+` clipboard;
  `<leader>rr`/`<leader>rc` normal+visual → search/Replace utils;
  `<leader>mc` normal+visual → markdown callout utils;
  `<leader>uC` → `require("snacks").picker.colorschemes()` (plugin added
  Step 2; guard not needed once Step 2 lands).
- `lua/avokad/config/autocmds.lua`: placeholder file with a comment.
- `lua/avokad/config/commands.lua`: call
  `require("avokad.utils.markdown_callout").setup()`.
- Create empty `lua/avokad/plugins/init.lua` returning `{}` for now.
- Create `init.lua` with the load order above.
- Verify: `:restart` no errors; `:messages` clean; check options with a
  headless probe (write results to a scratch file, not stdout); check
  `<leader>rr`, `<leader>rc`, `<leader>mc`, `jk` exist; `:checkhealth` clean;
  TUI smoke test.
- Update `keymaps.md` with basic keymaps (`Space` leader, `rr/rc`, `mc`, `jk`).
- Commit: `nvim: base config skeleton and utils`.

## Step 2 — Plugin manager + UI/editing/themes batch

- `lua/avokad/plugins/init.lua`: one `vim.pack.add({ ... }, { confirm = false })` listing all plugin
  sources above, so missing plugins install silently on headless bootstrap and interactive first runs;
  require each per-plugin config file (dot-free names).
- Per-plugin files (minimal config, plugin defaults unless stated):
  - `snacks.lua`: `require("snacks").setup({ dashboard = {
    enabled = true, sections = { header, keys, recent_files (cwd = true,
    limit = 8), projects (limit = 5) }, preset = { keys = f/g/n/c/s/q
    (Find File, Find Text, New File, Config, Restore Session, Quit) } },
    picker = { sources
    = { files = { hidden = true }, grep = { hidden = true }, explorer = {
    hidden = true }, select = { layout = { preset = "select", layout = {
    row = 2, width = 62, min_width = 62 } } } } }, explorer = { enabled
    = true }, notifier = { enabled = true }, statuscolumn = { enabled =
    true }, indent = { enabled = true }, words = { enabled = true }, input
    = { enabled = true, win = { width = 62 } }, lazygit = { enabled =
    true }, scroll = { enabled = false } })`. Dashboard omits the default
    `startup` section (requires lazy.nvim) and lazy-only session detection;
    dashboard auto-opens only on empty startup with no file arguments; the
    `s` key calls persistence directly. `lazygit` keeps
    default `configure = true` (theme + nvim-remote). Bind `<leader>gg` to
    `Snacks.lazygit({ cwd = Snacks.git.get_root() })` (git root, falling back
    to cwd outside a repo) and `<leader>gG` to `Snacks.lazygit()` (cwd);
    record both in cheatsheet.
  - `which-key.lua`: floating window with rounded border anchored to the bottom-
    left corner of the active window; wrap the view renderer to constrain and
    position it per active window (`win.width`/`win.height` constrained, then
    `nvim_win_set_config` after render).
  - `lualine.lua`: `require("lualine").setup({ options = { disabled_filetypes
    = { statusline = { "snacks_dashboard" } } } })`; hides statusline on the
    dashboard (same as LazyVim). If it complains about missing
    `nvim-web-devicons`, set `options = { icons_enabled = false }` instead of
    adding a plugin.
  - `nui.lua` (Noice dependency) and `noice.lua`: floating command line at
    row 3, 60 columns (`cmdline_popup` view); messages routed to Snacks
    notifier (view `notify`, errors/warnings `notify`, history `messages`,
    `view_search = false`); Noice notify/popupmenu disabled; LSP progress,
    hover and signature disabled (built-ins handle them), LSP messages via
    notify.
  - `persistence.lua`: `require("persistence").setup({})`; auto-saves session
    on exit in `stdpath("state")/sessions` per cwd and git branch (need >= 1
    named file buffer); manual restore via keymaps `<leader>qs`/`qS`/`ql`/`qd`
    and dashboard `s` (`persistence.load()`), no auto-restore. On
    `PersistenceSavePre`, close open Snacks picker layouts synchronously so
    explorer/transient panes are not saved as empty buffers.
  - `flash.lua`: keymaps `s` jump (n/x/o), `S` Treesitter (n/o/x), `r` remote
    (o), `R` Treesitter search (o/x), `<C-s>` toggle search (c), using
    `require("flash")`.
  - `mini-ai.lua`: `require("mini.ai").setup({})`.
  - `mini-surround.lua`: `require("mini.surround").setup({ mappings = { add =
    "gsa", delete = "gsd", find = "gsf", find_left = "gsF", highlight = "gsh",
    replace = "gsr", suffix_last = "l", suffix_next = "n" } })` — required to
    avoid the flash `s` prefix conflict.
  - `mini-pairs.lua`, `mini-diff.lua`, `mini-move.lua`, `mini-splitjoin.lua`,
    `mini-icons.lua`: default `setup({})`.
  - `themes.lua`: minimal setup for all colorscheme plugins
    (`catppuccin`, `tokyonight`, `solarized-osaka`); themes intentionally share
    one file to keep `plugins/` uncluttered. Set default colorscheme
    `catppuccin-macchiato` via `vim.cmd.colorscheme(...)` in options or init;
    keep all flavors selectable. `mini.base16` has no static setup: its palette
    is the active Omarchy theme's, applied by `utils/omarchy.lua` (see Change
    log).
- Verify: `:restart` clean startup; every plugin loads (no unloaded/errors);
  `:checkhealth`; flash `s` has no delay (mini.surround `gs*` mappings present,
  no `s*` surround maps); `<leader>uC` opens colorscheme picker; snacks picker
  shows hidden files; pick a theme, quit and reopen Neovim → same theme
  restored; deleting the state file falls back to `catppuccin-macchiato`; TUI
  smoke.
- Update `keymaps.md`: all plugin default keymaps + built-ins relied on +
  blank actions (render toggle later etc.).
- Commit: `nvim: add ui, editing, theme plugins`.

## Step 3 — LSP stack and tooling

- Add to `vim.pack.add`: mason, mason-tool-installer, nvim-lspconfig,
  conform, nvim-lint, nvim-treesitter.
- `mason.lua`: `require("mason").setup()`; `require("mason-tool-installer").setup({
  ensure_installed = { servers, linters, formatters, "tree-sitter-cli" },
  run_on_start = true, auto_update = false })`.
  - Servers (Mason package names): `bash-language-server`, `css-lsp`,
    `html-lsp`, `json-lsp`, `lemminx`, `lua-language-server`, `marksman`.
    C# and SQL servers are installer-owned, not Mason-owned:
    `roslyn-language-server` comes from the `dotnet.sh` dotnet-tool step
    and `sqls` from the `neovim.sh` step (Go build on macOS, official
    release zip on Linux). The `roslyn.nvim` plugin provides the Roslyn LSP
    client and solution/project discovery.
  - Linters: `eslint_d`, `htmlhint`, `jsonlint`, `markdownlint-cli2`,
    `shellcheck`.
  - Formatters: `prettierd`, `shfmt`, `stylua`, `xmlformatter`. `csharpier`
    is installed by the `dotnet.sh` step, not Mason, and skipped when Neovim is
    not installed.
  - No runtime condition helper is needed in `mason.lua`; the list is fixed.
- `after/lsp/<server>.lua` for all 9 servers: `bashls`, `cssls`, `html`,
  `jsonls`, `lemminx`, `lua_ls`, `marksman`, `roslyn`, `sqls` (empty files
  allowed; `roslyn.lua` overrides roslyn.nvim's client config if needed).
- `lspconfig.lua`: `vim.lsp.enable` for `bashls`, `cssls`, `html`, `jsonls`,
  `lemminx`, `lua_ls`, `marksman`, plus `sqls` only when
  `vim.fn.executable("sqls") == 1` (missing binary skips the server instead of
  logging an invalid-config error). C# is enabled by roslyn.nvim's plugin file.
  Rely on 0.13 built-in
  LSP keymaps (`gra`, `gri`, `grn`, `grr`, `grt`, `grx`, `gO`, `K`, insert
  `<C-s>`), plus buffer-local `LspAttach` maps `gd` (definition) and `gI`
  (implementation) in keymaps.lua. Add `vim.lsp.config("*", { capabilities =
  require("blink.cmp").get_lsp_capabilities() })` when blink lands (Step 4) if
  completion from LSP needs it per blink docs.
- `roslyn.lua`: when `vim.fn.executable("roslyn-language-server") == 1`, call
  `require("roslyn").setup({ filewatching = "roslyn" })`; otherwise set
  `vim.g.loaded_roslyn_plugin = true` during init so the plugin's unconditional
  `vim.lsp.enable("roslyn")` is skipped on profiles without .NET.
  `filewatching = "roslyn"` sets `workspace.didChangeWatchedFiles.dynamicRegistration
  = false`, so Roslyn uses its own in-process watcher; that watcher checks
  `Directory.Exists` and skips nonexistent pack directories instead of Neovim's
  watcher logging an INFO `ENOENT` for the missing default macOS path
  `/usr/local/share/dotnet/packs` while the SDK lives in `~/.dotnet`.
- `conform.lua`: `require("conform").setup({ formatters_by_ft = { javascript =
  { "prettierd" }, javascriptreact = { "prettierd" }, typescript = {
  "prettierd" }, typescriptreact = { "prettierd" }, json = { "prettierd" },
  jsonc = { "prettierd" }, css = { "prettierd" }, scss = { "prettierd" },
  less = { "prettierd" }, html = { "prettierd" }, markdown = { "prettierd" },
  yaml = { "prettierd" }, graphql = { "prettierd" }, cs = { "csharpier" },
  xml = { "xmlformatter" }, lua = { "stylua" }, sh = { "shfmt" } },
  format_on_save = { timeout_ms = 1000, lsp_format = "fallback" } })`; no
  format keymap (cheatsheet blank "format buffer").
- `lint.lua`: `require("lint").linters_by_ft = { sh = { "shellcheck" }, zsh =
  { "shellcheck" }, javascript = { "eslint_d" }, javascriptreact = {
  "eslint_d" }, typescript = { "eslint_d" }, typescriptreact = { "eslint_d" },
  html = { "htmlhint" }, json = { "jsonlint" }, markdown = {
  "markdownlint-cli2" }, lua = { "luacheck" } }`; pass
  `--config ~/.markdownlint-cli2.jsonc -` to the markdownlint-cli2 linter when
  that linked file exists; autocmd on `BufWritePost`, `FileType`, `InsertLeave` →
  `require("lint").try_lint()`. No lint keymap. `luacheck` is installer-owned
  (Homebrew on macOS, LuaRocks on Linux).
- `treesitter.lua`: `require("nvim-treesitter").install({ ...all parsers from
  plan.md... })`; FileType autocmd starts highlighting/indent when
  `vim.treesitter.language.add(lang)`; `PackChanged` hook runs `TSUpdate` when
  nvim-treesitter install/update; defer install if tree-sitter CLI absent
  until `User MasonToolsUpdateCompleted`.
- Verify: `:checkhealth` (expect only environment warnings for unavailable
  runtimes); `vim.lsp.config` has all 9 servers;
  write temp `.lua` file → lua_ls attaches; conform formats a lua/sh sample;
  nvim-lint reports shellcheck on a bad sh file; treesitter parsers present;
  TUI smoke.
- Update `keymaps.md`: built-in LSP map section (+ blank entries for
  `gD`/`gy`, `]d`/`[d`, format buffer) and custom `gd`/`gI` notes.
- Commit: `nvim: add lsp, mason, conform, lint, treesitter`.

## Step 4 — Completion and Markdown

- Add to `vim.pack.add`: blink.cmp (branch `v1`), friendly-snippets,
  render-markdown.nvim (if not already listed from start; plugin list lives in
  one call).
- `blink.lua`: `require("blink.cmp").setup({ keymap = { preset = "enter" },
  fuzzy = { implementation = "lua" } })`; do **not** set
  `completion.list.selection.preselect` (leave default true). Pure-Lua fuzzy
  avoids downloading the native prebuilt binary. blink's own plugin file
  registers LSP capabilities via `vim.lsp.config("*")` on 0.11+, so no manual
  capability wiring is needed.
- Auto-load friendly-snippets defaults; no custom mappings.
- `render-markdown.lua`: `require("render-markdown").setup({ latex = {
  enabled = false } })`; bind `<leader>um` to `:RenderMarkdown toggle<CR>`
  (same toggle mapping as LazyVim) and record it in cheatsheet.
- Verify: completion menu opens with `<CR>` accept, arrows/`<C-n>`/`<C-p>`
  select; markdown file renders; `:messages` clean; cheatsheet updated.
- Commit: `nvim: add completion and markdown rendering`.

## Step 5 — Cheatsheet, cleanup, final verification

- Complete `keymaps.md`: basic keymaps; all plugin keymaps (flash, mini.*,
  snacks window/actions, blink, which-key, lualine inert, treesitter/TS
  commands, LSP built-ins, conform/lint/toggle/format actions with blank
  keymaps where none exist); Neovim defaults relied on; note plugin default
  keys not remapped.
- Verify the config tree only contains files from the Target layout and has no
  references to unlisted plugins, removed files, or stray config files.
- Verify git scope: `git status --short` only `.config/nvim/**`; no installer
  changes; no secrets/site values.
- Final gates: fresh `nvim --headless` probe (errors/messages/checkhealth,
  keymap presence); real TUI smoke via tmux; `:restart` twice clean;
  `:packupdate`/plugin states; LSP attach matrix (`lspconfig` servers —
  unavailable runtimes skip gracefully); formatting + linting sample; verify no
  duplicate lhs conflicts across modes (especially `s` flash vs `gs*`
  surround).
- Leave installers untouched; report results and stop for user sign-off.

## Change log

Post-rewrite changes kept so the plan stays a trace of the intended config:

- Themes grouped into `plugins/themes.lua` (exception to one-file-per-plugin);
  persistence via `utils/theme.lua` (`ColorScheme` autocmd saves picked theme,
  restored at startup with `catppuccin-macchiato` fallback).
- Added `nui.nvim` + `noice.nvim`: top-aligned command-line popup (row 3,
  60 columns); all messages routed through Snacks notifier (`view = notify`),
  history `:messages`; Noice notify/popupmenu disabled; LSP progress/hover/
  signature disabled, LSP messages notify.
- Added `utils/search_count.lua` (booted in `config/autocmds.lua`): floating
  `[x/y]` badge next to focused search match via `vim.ui_attach` ext_messages;
  Noice `messages.view_search = false`; hides on cursor leave/context changes
  and `<Esc>`; `<Esc>` clears active highlights and hides badge.
- `which-key.lua`: rounded-border floating popup capped at 60 columns, anchored
  bottom-left of the active window by wrapping the view renderer; footer moved
  with view and redrawn.
- Snacks custom behavior: picker sources include hidden files; explorer hidden
  files; `select` layout row 2 width 62; `input` width 62; notification style
  `winblend = 0`; dashboard (see below). Custom keys: `;b` buffers (list
  focus), `;f` files (input focus), `;g` grep, `;k` keymaps, `;n`
  notifications, `<leader>e` explorer, `<leader>gg` Lazygit at git root,
  `<leader>gG` Lazygit cwd, `<leader>uC` colorscheme picker.
- Window navigation `<C-h/j/k/l>` normal mode only (maps to `<C-w>h/j/k/l`);
  diagnostics `<leader>cd` → `vim.diagnostic.open_float`.
- LSP: 0.13 built-in defaults documented (including `gra` n/x, tagfunc jumps
  `<C-]>`/`<C-w>]`/`<C-w>}`, `gx` document links); added buffer-local
  `LspAttach` maps `gd` (definition) and `gI` (implementation); built-in `gri`
  remains.
- blink.cmp: `enter` preset, pure-Lua fuzzy matcher, default preselect;
  documentation `auto_show = true` with 500 ms delay (snippet source resolves
  snippet body into `detail`, giving snippet previews). friendly-snippets
  auto-loads; render-markdown latex off with `<leader>um` →
  `:RenderMarkdown toggle<CR>`.
- Snacks dashboard enabled: sections header + keys + recent_files (cwd = true,
  limit 8) + projects (limit 5); custom preset keys f/g/n/c/q (no lazy.nvim or
  session actions); lualine statusline hidden for `snacks_dashboard`. Auto-opens
  only on empty startup with no file arguments.
- Sessions: added `folke/persistence.nvim` with `require("persistence").setup({})`
  (auto-save on exit to `stdpath("state")/sessions` per cwd/git branch, need >= 1
  named file buffer; no auto-restore). Keymaps `<leader>qd` (stop saving),
  `<leader>ql` (last session), `<leader>qs` (current directory/branch),
  `<leader>qS` (select session via `vim.ui.select`). Dashboard preset key `s`
  Restore Session calls `require("persistence").load()` directly because Snacks'
  session plugin detection is lazy.nvim-only and cannot see vim.pack plugins.
- Session fix: `PersistenceSavePre` autocmd in `plugins/persistence.lua` closes
  open Snacks picker layouts before `mksession`; explorer splits are transient
  and previously restored as empty buffers. Sessions now save only file
  windows; restore layout without the explorer pane.
- Git ignores consolidated into the single repository-root `.gitignore`, grouped
  by app: Neovim lockfiles (`nvim-pack-lock.json`, `lazy-lock.json`) now live
  there; deleted nested `.config/nvim/.gitignore` and dropped its unused
  template patterns (`.tests`, `doc/tags`, `debug`, `.repro`, `*.log`, `data`,
  duplicate `tt.*`/`foo.*`).
- Plugin bootstrap: `vim.pack.add(..., { confirm = false })` for silent plugin
  installation in headless bootstrap and interactive first runs.
- Tool ownership: `mason.lua` no longer installs `csharp-language-server`,
  `csharpier`, or `sqls`; `dotnet.sh` installs `csharp-ls` and `csharpier`
  via dotnet-tool steps, and `neovim.sh` installs `sqls` (Go build on macOS,
  release zip on Linux). `lspconfig.lua` gates `csharp_ls` and `sqls` on
  `vim.fn.executable(...) == 1`.
- Lua linting restored: `lint.lua` includes `lua = { "luacheck" }`; the
  Homebrew `luacheck` / Linux LuaRocks stack stays in the installer. The
  markdownlint-cli2 linter receives the installer-linked
  `~/.markdownlint-cli2.jsonc` via `--config` when that file exists.
- C# language server switched to Roslyn: added `seblyng/roslyn.nvim` to
  `vim.pack.add` and `plugins/roslyn.lua` (guarded on
  `roslyn-language-server` executable); replaced `after/lsp/csharp_ls.lua` with
  `after/lsp/roslyn.lua`. `lspconfig.lua` no longer enables `csharp_ls`.
  `dotnet.sh` now installs `roslyn-language-server` via the shared
  `install_dotnet_tool` helper with `ROSLYN_LS_VERSION`; the same helper makes
  csharpier version-aware and removes `install_csharp_ls`/`CSHARP_LS_VERSION`.
- Roslyn file watching: `plugins/roslyn.lua` now calls
  `require("roslyn").setup({ filewatching = "roslyn" })`. Roslyn registers the
  platform default `/usr/local/share/dotnet/packs` even when
  `DOTNET_ROOT=~/.dotnet`; when that path is absent Neovim logs an INFO
  `file watcher failed: ENOENT` notice. With `"roslyn"`, Roslyn disables
  Neovim's dynamic watcher registration and uses its own in-process watcher
  (which skips missing directories via `Directory.Exists`), keeping file
  watching active and avoiding the notice.
- Dotnet block renamed: `features/neovim-dotnet.sh` → `features/dotnet.sh`
  with block token `dotnet`; it no longer requires `neovim`.
  `csharpier` and `roslyn-language-server` are skipped when Neovim is not
  installed, while the .NET SDK and shell environment still install. Profiles
  may omit the `neovim` block; `editor_bootstrap` skips cleanly when absent.
- Omarchy theme bridge (prototype): added `nvim-mini/mini.base16` and
  `utils/omarchy.lua`. When Omarchy's rendered palette file
  (`~/.local/state/omarchy/current/theme/avokad-nvim.lua`, rendered by Omarchy
  from the user template `~/.config/omarchy/themed/avokad-nvim.lua.tpl`) is
  present, `setup()` applies its base16 palette with
  `mini.base16.setup({ palette = ... })`, sets `vim.g.colors_name = "omarchy"`
  and fires `ColorScheme`; `plugins/init.lua` then skips the saved-colorscheme
  restore. An fs-event watcher on `~/.local/state/omarchy/current` (300 ms
  debounce) re-applies after `omarchy theme set`. On other systems the module
  returns false and the saved-colorscheme flow is unchanged. `themes.lua` has
  no static mini.base16 setup.
- Remote clipboard: `utils/remote_clipboard.lua` `setup()` (called from
  `config/options.lua`) sets `vim.g.clipboard = "osc52"` when there is no local
  clipboard — Linux without `DISPLAY`/`WAYLAND_DISPLAY`, or an SSH session —
  unless tmux is present. `vim.o.clipboard = ""` again and `<leader>y`/
  `<leader>Y`/`<leader>p`/`<leader>P` (normal+visual → `"+`) are restored, so
  plain `y`/`p` never trigger an OSC 52 read. `tests/nvim-clipboard.sh` covers
  provider selection and an OSC 52 copy against a terminal stand-in.
