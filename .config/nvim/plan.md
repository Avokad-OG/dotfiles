# Neovim config plan (decision record)

This is the decision record for the Neovim configuration at
`~/dotfiles/.config/nvim`. The clean-slate implementation recipe is in
`implementation_plan.md`; working rules are in `AGENTS.md`.
<https://www.devas.life/effective-neovim-setup-for-agentic-coding-towards-2027/>
was used as a reference, not copied.

Adding technical complexity to integrate wishlist items is NEVER a good idea. If
adding a wishlist feature demands technical complexity, let the user know before
implementing anything.

This config owns `~/dotfiles/.config/nvim`; other directories under
`~/dotfiles/.config/` are not modified. The installer feature blocks are now
aligned with these decisions: `features/neovim.sh` owns Neovim >= 0.13, the
parser and Mason inventories, `luacheck` (Homebrew on macOS, LuaRocks on Linux)
and `sqls` (Go build on macOS, release zip on Linux); `features/dotnet.sh`
owns the .NET SDK, `csharpier` and `roslyn-language-server`; `lib.sh` holds the
version pins and `docs/` describes the mirrored inventories.

## AGENTS.md

Working rules live in `.config/nvim/AGENTS.md`; keep them in sync with this
record. Rules currently encoded there:

- Modify only `~/dotfiles/.config/nvim`; never touch other `.config/` dirs or
  installers until told.
- Work on branch `nvim-rewrite` (from `main`); edit live and reload with
  `:restart`.
- Target Neovim 0.13+ built-ins: `vim.pack`, `vim.lsp.enable`, `ui2`,
  `after/lsp/<server>.lua`, `:restart`.
- Lua namespace: all code under `lua/avokad/` — `config/` for config,
  `plugins/` for plugin configs, `utils/` for custom features — so future
  configs can reuse this structure.
- `init.lua` load order: `vim.loader` →
  `lua/avokad/config/{options,keymaps,autocmds,commands}` →
  `avokad.plugins.init`.
- Plugin install layout: one `vim.pack.add()` in `lua/avokad/plugins/init.lua`;
  one config file per plugin at `lua/avokad/plugins/<name>.lua` (no dots in
  filenames). Exception: all colorscheme plugins are configured together in
  `lua/avokad/plugins/themes.lua`.
- Every Lua file starts with a comment stating its purpose; add section and
  inline comments for non-obvious logic.
- Keep plugin configs minimal (load without errors) and use plugin defaults;
  customize only when asked.
- For new features check snacks.nvim first, then standalone mini.nvim modules;
  never install the full mini suite.
- Do not port old plugin keymaps; use plugin defaults. Record all plugin
  keymaps, relied-on Neovim built-in keymaps and actions lacking keymaps
  (blank) in `keymaps.md`.
- Tell the user before adding technical complexity for a wishlist item.
- Implementation steps (config setup, custom feature, plugin install) must be
  small, dependency-ordered and testable. Headless exit code 0 alone is not
  proof.
- Update `keymaps.md` whenever a plugin is installed.
- `nvim-pack-lock.json` stays gitignored.
- OS installers stay untouched until told.
- Do not commit changes until the user confirms the unstaged code changes are
  OK to go; leave changes unstaged for review, then commit with a descriptive
  message.

## Directives

The version of Neovim to install is 0.13 or newer.

Work on branch `nvim-rewrite` (from `main`); edit live and reload with
`:restart`.

Target Neovim 0.13+ built-ins: `vim.pack` (with `{ confirm = false }` for
silent first-run plugin installs), `vim.lsp.enable`, `ui2`,
`after/lsp/<server>.lua`, `:restart`, and the 0.13 built-in LSP keymaps.

`nvim-pack-lock.json` and legacy `lazy-lock.json` are ignored in the single
repo-root `.gitignore` (grouped under Neovim); there is no nested
`.config/nvim/.gitignore`.

The config is designed clean-slate and the installer feature blocks mirror its
inventories: `features/neovim.sh` owns Neovim, the parser/Mason inventories,
`luacheck` and `sqls`; `features/dotnet.sh` owns the .NET SDK,
`csharpier` and `roslyn-language-server`. Keep the parser and Mason lists in
sync with `treesitter.lua` and `mason.lua`.

## Pre-requisites

Tools installed by the installer blocks (assume present for this config):

- `.NET SDK` — `roslyn-language-server` (Roslyn LSP for C#) and `csharpier`
- `Go` — `sqls` (native build on macOS; Linux uses the release zip)
- `Lua 5.4` + `LuaRocks` (Linux; Homebrew `luacheck` on macOS) — `luacheck`
- `Node.js` + `npm` — runtime for the npm-based Mason tools:
  bash-language-server, css-lsp, html-lsp, json-lsp, prettierd, eslint_d,
  htmlhint, jsonlint, markdownlint-cli2
- `Python 3` with venv/pip — `xmlformatter`
- `git`, `curl`/`wget`, `unzip`, `tar`, `gzip` — Mason
- `gcc`/`cc` + `make` — tree-sitter parser builds; Mason installs
  `tree-sitter-cli`
- `ripgrep`, `fd` — picker search/file finding; `lazygit` — Git UI; Nerd Font —
  icons
- Prebuilt binaries need no runtime: lemminx, lua_ls, marksman, shellcheck,
  shfmt, stylua

## Core plugins to keep

Plugin file layout:

- Lua namespace: everything lives under `lua/avokad/` (`config/` for config,
  `plugins/` for plugins, `utils/` for custom features) so other configs can
  reuse the structure.
- `lua/avokad/plugins/init.lua`: one `vim.pack.add()` listing all plugins, then
  requires each per-plugin config file.
- Per-plugin file: `lua/avokad/plugins/<name>.lua`; no dots in filenames (e.g.
  `blink.lua`, `mini-icons.lua`). Minimum config so the plugin loads without
  errors. Exception: all colorscheme plugins are grouped in
  `lua/avokad/plugins/themes.lua`.
- Custom features live in `lua/avokad/utils/`: `search_replace.lua`,
  `markdown_callout.lua`, `search_count.lua` (floating search-count badge) and
  `theme.lua` (persist/restore the picked colorscheme).
- `init.lua`: `vim.loader` → `lua/avokad/config/{options,keymaps,autocmds,commands}`
  → `avokad.plugins.init`.

Plugin configs stay minimal, starting from defaults. Intentional deviations are
recorded in the sections below and implemented in the matching
`plugins/<name>.lua`; customize only when asked.

If any plugins in the following list conflict with each other, or if a
snacks.nvim version exists, let me know.

### LSP stack

- Mason.nvim + mason-tool-installer (`run_on_start = true`,
  `auto_update = false`)
- nvim-lspconfig
- roslyn.nvim (C# client and solution/project discovery; `filewatching =
  "roslyn"` uses Roslyn's built-in watcher instead of Neovim's)
- conform.nvim
- nvim-lint

Server enablement: `vim.lsp.enable()` for all listed servers. Create
`after/lsp/<server>.lua` for every listed server (empty allowed; `roslyn.lua`
is empty and Roslyn's client options live in `plugins/roslyn.lua`). Use Neovim
0.13 built-in LSP keymaps plus the buffer-local `gd`/`gI` maps below.

Formatting / linting wiring (these plugins have no defaults):

- `conform.nvim`: `formatters_by_ft` — prettierd (js/jsx/ts/tsx/json/jsonc/css/
  scss/less/html/markdown/yaml/graphql), csharpier (cs), xmlformatter (xml),
  stylua (lua), shfmt (sh); `format_on_save = { timeout_ms = 1000,
  lsp_format = "fallback" }`.
- `nvim-lint`: `linters_by_ft` — shellcheck (sh, zsh), eslint_d (js/jsx/ts/tsx),
  htmlhint (html), jsonlint (json), markdownlint-cli2 (markdown), luacheck
  (lua); autocmd on `BufWritePost`, `FileType`, `InsertLeave` runs
  `require("lint").try_lint()`. Pass `--config ~/.markdownlint-cli2.jsonc -` to
  `markdownlint-cli2` when that linked file exists. `configure_eslint_d()`
  points `eslint_d` at the project's local ESLint when present, otherwise at
  Mason's bundled ESLint to avoid Debian's root-owned system ESLint.
- No custom format/lint keymaps; cheatsheet lists "format buffer" with a blank
  keymap.

Install on start:

- Mason:
  - Servers: bash-language-server, css-lsp, html-lsp, json-lsp, lemminx,
    lua-language-server, marksman
  - Linters: eslint_d, htmlhint, jsonlint, markdownlint-cli2, shellcheck
  - Formatters: prettierd, shfmt, stylua, xmlformatter
  - Compiler: tree-sitter-cli (binary `tree-sitter`, used by nvim-treesitter)
- Installer-owned, not Mason:
  - `roslyn-language-server` — C# LSP server, installed as a pinned .NET tool
    by `dotnet.sh`; consumed by `roslyn.nvim`
  - `sqls` — SQL LSP server, installed by `neovim.sh` (Go build on macOS,
    release zip on Linux)
  - `csharpier` — C# formatter, installed as a pinned .NET tool by
    `dotnet.sh`
  - `luacheck` — Lua linter, installed by `neovim.sh` (Homebrew on macOS,
    LuaRocks on Linux)

### Completion

- blink.cmp + friendly snippets; `keymap.preset = "enter"`, leave
  `completion.list.selection.preselect` default (true). Add blink keymaps to
  cheatsheet. Use branch `v1` (main is the breaking v2) and the pure-Lua fuzzy
  matcher (`fuzzy.implementation = "lua"`) to avoid runtime binary downloads.
  `completion.documentation.auto_show = true` with a 500 ms delay previews the
  focused item and the expanded snippet body for snippet entries.

### Syntax

- nvim-treesitter (main branch API); FileType autocmd enables highlighting and
  Treesitter indentation when the parser is available, missing parsers are
  installed with `require("nvim-treesitter").install(parsers)`, `PackChanged`
  runs `TSUpdate` on install/update, and installation is retried after
  `User MasonToolsUpdateCompleted` when `tree-sitter` is not yet on PATH.
- Installed by default: bash, c, c_sharp, cmake, cpp, css, diff, gitignore,
  graphql, html, http, java, javascript, jsdoc, json, lua, luadoc, luap,
  markdown, markdown_inline, php, printf, python, query, regex, rust, scss, sql,
  toml, tsx, typescript, vim, vimdoc, xml, yaml

### Snacks.nvim

> [!IMPORTANT]
>
> We're not going to use the full suite, but when we check for features to add,
> first look into snacks.nvim to see if there is an existing feature that can
> solve the issue at hand.

- picker (`sources.files.hidden = true`, `sources.grep.hidden = true`,
  `sources.explorer.hidden = true`, `select` layout row 2 width 62)
- explorer (enabled; hidden files shown)
- notifier (enabled; `winblend = 0` for opaque toasts)
- statuscolumn
- indent
- word highlighting (words)
- input (enabled; width 62, top-aligned with select and the Noice cmdline)
- lazygit (default `configure = true` syncs theme + nvim-remote); `<leader>gg`
  opens at the Git root, `<leader>gG` in the current working directory
- dashboard (enabled; sections header, keys, recent_files `cwd = true` limit 8,
  projects limit 5; custom preset keys `f/g/n/c/s/q`; no lazy.nvim startup
  section or lazy-only session detection; `s` calls `persistence.load()`)
- scroll disabled (`scroll.enabled = false`)
- custom keymaps: `;b` buffers, `;f` files, `;g` grep, `;k` keymaps, `;n`
  notifications, `<leader>e` explorer, `<leader>uC` colorscheme picker

### Mini.nvim

> [!IMPORTANT]
>
> We're not going to use the full suite, but when we check for features to add,
> first look into snacks.nvim to see if there is an existing feature that can
> solve the issue at hand, then look into mini.nvim DON'T install the full
> suite, we'll install each plugin independently if needed

- ai
- surround (mappings `gs` prefix: `gsa/gsd/gsf/gsF/gsh/gsr` — avoids flash
  `s` conflict)
- pairs
- diff
- move
- splitjoin
- mini.icons

### Editing

- use mini.nvim - DON'T install full suite
- auto-completion (with easy way of selecting proposals)
- formatting depending on file type - format on save
- linter plugin
- lsp plugin
- render-markdown.nvim (no keymaps; toggle in cheatsheet; LaTeX rendering
  disabled)
- flash.nvim — keymaps: `s` jump (n/x/o), `S` Treesitter (n/o/x), `r` remote
  (o), `R` Treesitter search (o/x), `<C-s>` toggle search (c)
- noice.nvim + nui.nvim (Noice dependency): floating command-line popup at row
  3, 60 columns; messages routed to the Snacks notifier (`view = notify`, history
  `messages`, errors/warnings `notify`, `view_search = false`); Noice notify and
  popupmenu disabled; LSP progress/hover/signature disabled, LSP messages via
  `notify`
- persistence.nvim: auto-saves the session on exit in
  `stdpath("state")/sessions` per cwd and git branch (at least one named file
  buffer); no auto-restore; keymaps `<leader>qd`/`ql`/`qs`/`qS`; on
  `PersistenceSavePre` close open Snacks picker layouts before `mksession`
- `search_count.lua`: floating `[x/y]` badge next to the focused match via
  `vim.ui_attach`; hides on cursor leave/context changes and `<Esc>`; Noice
  `view_search = false`

### Git

- Lazygit - opened in a floating window using snacks.nvim and keymaps
  `<leader>gg` (Git root) / `<leader>gG` (cwd)

### Misc

- which-key.nvim (rounded floating popup capped at 60 columns, anchored to the
  bottom-left of the active window by wrapping the view renderer)
- lualine.nvim (statusline hidden on the Snacks dashboard)
- nui.nvim (Noice dependency; no setup needed)

### To consider

Don't apply install them yet, we'll keep them in mind if we ever need them

- mini.cmdline
- mini.tabline

## Themes

Colorscheme plugins:

- catppuccin (all flavors)
- tokyonight (all flavors)
- solarized-osaka
- mini.base16 (palette engine; no static setup — the `omarchy` scheme is the
  active Omarchy theme's palette, applied by `utils/omarchy.lua`)

Theme picker: `Snacks.picker.colorschemes()` on `<leader>uC`. Selected theme
persists across sessions (saved to `stdpath("state")/colorscheme`, restored on
startup); missing or invalid state falls back to `catppuccin-macchiato`.

On Omarchy the desktop theme owns the colorscheme: Omarchy renders the
`avokad-nvim.lua.tpl` user template (a base16 palette from the theme's
colors.toml) into its state directory on every `omarchy theme set`, and
`utils/omarchy.lua` applies it with mini.base16 at startup and re-applies on
live theme switches (fs-event watch). While an Omarchy palette is available
the saved-colorscheme restore is skipped.

## Clipboard

- `vim.o.clipboard = ""` — plain `y`/`p` stay on Neovim's registers; the OS
  clipboard is reached through `<leader>y`/`<leader>Y`/`<leader>p`/`<leader>P`
  (`"+`), in normal and visual mode.
- `utils/remote_clipboard.lua` sets `vim.g.clipboard = "osc52"` when there is
  no local clipboard (Linux with no display, or any SSH session, unless tmux
  provides its own), so copies in a VM reach the client terminal's clipboard.

## Editor options

- `number = true`, `relativenumber = true` (hybrid numbers)
- `wrap = true`, `linebreak = true`, `breakindent = true`
- Indent: spaces, width 2 (`expandtab`, `tabstop=2`, `shiftwidth=2`,
  `softtabstop=0`)
- `mouse = "a"` (default)
- `swapfile = false`, `writebackup = false`
- `winborder = "rounded"`
- `title = true`
- `showmatch = true`, `matchtime = 2`
- `ttimeoutlen = 0`
- `scrolloff = 10`
- `wildignore`: `*/node_modules/*`, `*.o`, `*.obj`, `*.pyc`, `*.class`, `*.jar`
- `path` append `**`
- `iskeyword` add `-`
- `undofile = true` (default `undodir`)
- `cmdheight = 0`, `laststatus = 3`
- `pumheight = 10`, `pumblend = 10`
- `ignorecase = true`, `smartcase = true`
- `splitbelow = true`, `splitright = true`
- `signcolumn = "yes"`
- Optional .NET helper in `options.lua`: when `~/.dotnet/dotnet` is executable,
  set `DOTNET_ROOT=~/.dotnet` and prepend it to `PATH`; otherwise do nothing
  (drop mise branch)

## Basic keymaps

- Leader: `Space`
- `<Esc>` (normal): clear active search highlights and hide the search count
  badge
- `<C-h/j/k/l>` (normal): move to left/lower/upper/right window; normal mode
  only (`<C-l>` replaces Neovim 0.13's default CTRL-L)
- `<leader>rr` / `<leader>rc` — search & replace (no confirm / confirm), literal
  search, normal+visual (visual prefills selection)
- `<leader>mc` — Markdown callout insert/wrap (Markdown buffers)
- `<leader>cd` — diagnostic details floating window
- `<leader>um` — toggle Markdown rendering (`:RenderMarkdown toggle`)
- `jk` (insert) → `<Esc>`
- Plugin keymaps (full cheatsheet in `keymaps.md`): Snacks `;b`/`;f`/`;g`/`;k`/
  `;n`, `<leader>e`, `<leader>gg`/`<leader>gG`, `<leader>uC` and dashboard
  `f/g/n/c/s/q`; persistence `<leader>qd`/`ql`/`qs`/`qS`; LSP buffer-local
  `gd`/`gI` plus 0.13 built-in `gr*` maps; flash `s/S/r/R/<C-s>`;
  mini.surround `gsa/gsd/gsf/gsF/gsh/gsr`

## To remove

Anything that is not listed in this document is to be removed.

Make a list of everything our new config will not need, including:

- tmux and everything linked to it (i.e., TPM, keybinding,
  tmux-navigator, etc.) --> we're using Rex now
- Anything linked to Omarchy
- Lazyvim
- lsp_signature.nvim
- trouble.nvim
- bufferline.nvim
- obsidian.nvim

Noice.nvim and persistence.nvim were originally listed here; both are now
installed deliberately (see Editing).

## Plugins' keymaps

Don't port current keymaps. We'll begin using plugins default keymaps. Take note
of the plugins not having default keymaps so we can manually assign them.

### Keymaps cheatsheet

This file records all the important basic keymaps, plus all the plugins keymaps.

Basic keymaps: I will ask you during daily use to add keymaps to that list.

Plugin keymaps: Each time we install a plugin, all its keymaps are added to the
file (including Neovim built-in defaults we rely on). Every installed plugin,
including helpers with no maps such as `nui.nvim` and
`mason-tool-installer.nvim`, has its own section; plugins with no keymaps state
their commands or "No keymaps". If some actions of the plugin don't have
keymaps, list the action but leave the keymap blank and notify me.

The end goal of this file is to generate a website I can access from my local
network. That file is the source of the site and must be used to feed its
content (outside header, footer). But that will be for later, just make sure to
format the cheatsheet in a way usable for a website.
