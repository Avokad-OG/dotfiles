# Wishlist for future config

This is the user's plan for the new neovim configuration. From this plan, you'll
build a stepped implementation plan for you to work. Each step of the
implementation plan is a small testable unit. You MUST order steps according to
dependences. You can use
https://www.devas.life/effective-neovim-setup-for-agentic-coding-towards-2027/
as an example, but DON'T copy it. We must have our own implementation plan
tailored to OUR needs.

Adding technical complexity to integrate wishlist items is NEVER a good idea. If
adding a wishlist feature demands technical complexity, let the user know before
implementing anything.

This aims at resetting the neovim config at `~/dotfiles/.config/nvim` only.
other directories under `~/dotfiles/.config/` are NOT to be modified.

Once we confirm the new setup works as expected, we'll modify the repo's
installers. Please don't modify them until I say so.

## AGENTS.md

Generate `.config/nvim/AGENTS.md` with the rules for working on this config.
Draft it for user approval before use.

Rules to encode:

- Modify only `~/dotfiles/.config/nvim`; do not touch other `.config/` dirs or
  installers until told.
- Work on branch `nvim-rewrite` (from `main`); edit live and reload with
  `:restart`.
- Target Neovim 0.13+ built-ins: `vim.pack`, `vim.lsp.enable`, `ui2`,
  `after/lsp/<server>.lua`, `:restart`.
- Lua namespace: all code under `lua/avokad/...` (`config/` for config,
  `plugins/` for plugins, `utils/` for custom features) so future configs can reuse this structure.
- `init.lua` load order: `vim.loader` → `lua/avokad/config/{options,keymaps,autocmds,commands}`
  → `avokad.plugins.init`.
- Plugin install layout: one `vim.pack.add()` in `lua/avokad/plugins/init.lua`;
  one config file per plugin at `lua/avokad/plugins/<name>.lua` (no dots in
  filenames). Exception: all colorscheme plugins are configured together in
  `lua/avokad/plugins/themes.lua`.
- Keep plugin configs minimal (load without errors) and use plugin defaults;
  customize only when asked.
- For new features check snacks.nvim first, then standalone mini.nvim modules;
  never install the full mini suite.
- Do not port old plugin keymaps; use plugin defaults. Record plugin keymaps
  and actions lacking keymaps in the cheatsheet.
- Tell the user before adding technical complexity for a wishlist item.
- Steps must be small, dependency-ordered and testable.
- Update the keymaps cheatsheet whenever a plugin is installed.

## Directives

The version of neovim to install is 0.13 or newer.

Work on branch `nvim-rewrite` (from `main`); edit live and reload with
`:restart`.

The config relies on built-ins that landed in 0.12+: `vim.pack`,
`vim.lsp.enable`, and the ui2 message UI.

`nvim-pack-lock.json` and `lazy-lock.json` are added to .gitignore

For this configuration, it's ok to contradict our established preference of
"installers pre-install everything". This plan doesn't include modifying the
installers, this will come at a later stage. DON'T take installers into
consideration for this plan.

## Pre-requisites

Some of the features to add to our configuration requires CLI tools to be
installed. Investigate all the dependences and have a list of required tools to
install prior to installing our neovim config.

Known pre-requisites (installed by installers; assume present for this config):

- `.NET SDK` — csharp_ls, csharpier
- `Go` — sqls
- `Node.js` + `npm` — runtime for npm-based tools (Mason uses `npm` to
  install: bashls, cssls, html, jsonls, prettierd, eslint_d, htmlhint,
  jsonlint, markdownlint-cli2)
- `Python 3` with venv/pip — xmlformatter
- `git`, `curl`/`wget`, `unzip`, `tar`, `gzip` — Mason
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
- Custom features (search/replace, markdown callout) live in
  `lua/avokad/utils/`.
- `init.lua`: `vim.loader` → `lua/avokad/config/{options,keymaps,autocmds,commands}`
  → `avokad.plugins.init`.

Don't modify these plugins base configs, keep everything default. I'll
experience the default behaviours first and ask you to modify on a case by case
basis.

If any plugins in the following list conflict with each other, or if a
snacks.nvim version exists, let me know.

### LSP stack

Investigate the best practices and recommendations for installing/using/managing
Mason config.

- Mason.nvim + mason-tool-installer (`run_on_start`, Mason package names)
- nvim-lspconfig
- conform.nvim
- nvim-lint

Server enablement: `vim.lsp.enable()` for all listed servers. Create
`after/lsp/<server>.lua` for every listed server (empty allowed). Use Neovim 0.13
built-in LSP keymaps for now.

Formatting / linting wiring (these plugins have no defaults):

- `conform.nvim`: `formatters_by_ft` — prettierd (js/jsx/ts/tsx/json/jsonc/css/
  scss/less/html/markdown/yaml/graphql), csharpier (cs), xmlformatter (xml),
  stylua (lua), shfmt (sh); `format_on_save = { timeout_ms = 1000,
  lsp_format = "fallback" }`.
- `nvim-lint`: `linters_by_ft` — shellcheck (sh, zsh), eslint_d (js/jsx/ts/tsx),
  htmlhint (html), jsonlint (json), markdownlint-cli2 (markdown); autocmd on
  `BufWritePost`, `BufReadPost`, `InsertLeave` runs `require("lint").try_lint()`.
- No custom format/lint keymaps; cheatsheet lists "format buffer" with a blank
  keymap.

Install on start:

- Servers:
  - bash-language-server bashls
  - csharp-language-server csharp_ls (keywords: c#)
  - css-lsp cssls
  - html-lsp html
  - json-lsp jsonls
  - lemminx
  - lua-language-server lua_ls
  - marksman
  - sqls

- Linters:
  - eslint_d
  - htmlhint
  - jsonlint
  - markdownlint-cli2
  - shellcheck

- Formatters:
  - csharpier
  - prettierd
  - shfmt
  - stylua
  - xmlformatter

### Completion

- blink.cmp + friendly snippets; `keymap.preset = "enter"`, leave
  `completion.list.selection.preselect` default (true). Add blink keymaps to
  cheatsheet. Use branch `v1` (main is the breaking v2) and the pure-Lua fuzzy
  matcher (`fuzzy.implementation = "lua"`) to avoid runtime binary downloads.

### Syntax

- nvim-treesitter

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

- picker (`sources.files.hidden = true`, `sources.grep.hidden = true`)
- explorer
- notifier
- statuscolumn
- indent
- word highlighting (words)
- input
- lazygit (default `configure = true` syncs theme + nvim-remote)
- scroll disabled (`scroll.enabled = false`)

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
- render-markdown.nvim (no keymaps; record toggle in cheatsheet)
- flash.nvim — keymaps: `s` jump (n/x/o), `S` Treesitter (n/o/x), `r` remote
  (o), `R` Treesitter search (o/x), `<C-s>` toggle search (c)

### Git

- Lazygit - opened in a floating window using snacks.nvim and a keymap

### Misc

- which-key.nvim
- lualine.nvim

### To consider

Don't apply install them yet, we'll keep them in mind if we ever need them

- mini.cmdline
- mini.tabline

## Themes

Colorscheme plugins:

- catppuccin (all flavors)
- tokyonight (all flavors)
- solarized-osaka

Theme picker: `Snacks.picker.colorschemes()` on `<leader>uC`. Selected theme
persists across sessions (saved to `stdpath("state")/colorscheme`, restored on
startup).

## Clipboard

- `vim.o.clipboard = "unnamedplus"` (no `<leader>y` keymap needed)

## Editor options

- `relativenumber = true` (hybrid numbers)
- `wrap = true`
- Indent: spaces, width 2 (`expandtab`, `tabstop=2`, `shiftwidth=2`)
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
- Keep minimal `~/.dotnet` PATH/`DOTNET_ROOT` helper on stand-by (drop mise
  branch)

## Basic keymaps

- Leader: `Space`
- `<leader>rr` / `<leader>rc` — search & replace (no confirm / confirm), literal
  (fix current escaping bug)
- `<leader>mc` — Markdown callout insert (with/without selection)
- `jk` (insert) → `<Esc>`

## To remove

Anything that is not listed in this document is to be removed.

Make a list of everything our new config will not need, including:

- tmux and everything linked to it (i.e., TPM, keybinding, remote clipboard,
  tmux-navigator, etc.) --> we're using Rex now
- Anything linked to Omarchy
- Lazyvim
- lsp_signature.nvim
- noice.nvim
- trouble.nvim
- bufferline.nvim
- obsidian.nvim
- persistence.nvim

## Plugins' keymaps

Don't port current keymaps. We'll begin using plugins default keymaps. Take note
of the plugins not having default keymaps so we can manually assign them.

### Keymaps cheatsheet

This file records all the important basic keymaps, plus all the plugins keymaps.

Basic keymaps: I will ask you during daily use to add keymaps to the that list.

Plugin keymaps: Each time we install a plugin, all its keymaps are added to the
file (including Neovim built-in defaults we rely on). If some actions of the
plugin don't have keymaps, list the action but leave the keymap blank and notify
me.

The end goal of this file is to generate a website I can access from my local
network. That file is the source of the site and must be used to feed its
content (outside header, footer). But that will be for later, just make sure to
format the cheatsheet in a way usable for a website.
