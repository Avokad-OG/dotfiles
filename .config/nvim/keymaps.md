# Neovim keymaps

<!-- Source for the keymap cheatsheet website. Keep website-ready Markdown. -->

## Core keymaps

### General

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<Space>` | n/x/o | Leader | Map leader |
| `jk` | i | Exit insert mode (`<Esc>`) | |

### Diagnostics

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>cd` | n | Open diagnostic details | Floating window; `vim.diagnostic.open_float()` |

### Search and replace

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>rc` | n/x | Search and replace (confirm) | Literal search; visual prefills selection |
| `<leader>rr` | n/x | Search and replace (no confirm) | Literal search; visual prefills selection |

### Markdown callouts

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>mc` | n/x | Insert/wrap Markdown callout | Markdown buffers only; `:MarkdownCallout` command available |

## Plugin keymaps

### Snacks.nvim

Global keymaps:

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>uC` | n | Colorscheme picker | Live preview; selection persists across sessions |

Picker defaults (contextual, main keys):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<CR>` | n/i | Confirm selection | |
| `<Esc>` / `q` | n/i | Cancel/close | |
| `j` / `k`, `<Down>` / `<Up>` | n/i | Move selection | |
| `<c-j>` / `<c-k>`, `<c-n>` / `<c-p>` | n/i | Move selection | |
| `<Tab>` / `<S-Tab>` | n/i | Select and move next/prev | |
| `<c-s>` / `<c-v>` | n/i | Open in split / vsplit | |
| `<c-t>` | n/i | Open in tab | |
| `<a-h>` / `<a-i>` / `<a-f>` | n/i | Toggle hidden / ignored / follow | |
| `<a-p>` / `<a-m>` | n/i | Toggle preview / maximize | |
| `gg` / `G` | n | Jump to top / bottom | |
| `?` | n | Toggle help | |

### Flash.nvim

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<C-s>` | c | Toggle Flash Search | |
| `R` | o/x | Treesitter Search | |
| `S` | n/o/x | Treesitter jump | |
| `r` | o | Remote Flash | Operator-pending |
| `s` | n/x/o | Flash jump | |

### mini.ai

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `a` / `i` | o/x | Around / inside textobject | Prefix for textobject ids |
| `al` / `il` | o/x | Around / inside last textobject | |
| `an` / `in` | o/x | Around / inside next textobject | |
| `g[` / `g]` | n/o/x | Move to left / right edge of textobject | |

### mini.surround

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gsa` | n/x | Add surrounding | Visual: surround selection |
| `gsd` | n | Delete surrounding | Suffixes `l`/`n` for previous/next |
| `gsf` / `gsF` | n/o | Find right / left surrounding | Suffixes `l`/`n` for previous/next |
| `gsh` | n | Highlight surrounding | Suffix `l`/`n` |
| `gsr` | n | Replace surrounding | Suffix `l`/`n` |

### mini.pairs

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `(`, `[`, `{` | i | Open pair | Auto-close/insert |
| `)`, `]`, `}` | i | Close pair | Skip over existing close |
| `"`, `'`, `` ` `` | i | Close/open quote pair | |
| `<CR>` | i | MiniPairs `<CR>` | |
| `<BS>` | i | MiniPairs `<BS>` | |

### mini.diff

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gh` | n/x/o | Apply hunks / hunk range textobject | Operator/visual apply |
| `gH` | n/x | Reset hunks | Visual range reset |
| `[h` / `]h` | n/o/x | Previous / next hunk | |
| `[H` / `]H` | n/o/x | First / last hunk | |

### mini.move

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<M-h>` / `<M-l>` | n/x | Move line/selection left / right | |
| `<M-j>` / `<M-k>` | n/x | Move line/selection down / up | |

### mini.splitjoin

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gS` | n/x | Toggle arguments | Split/join arguments |

### mini.icons

No keymaps.

### which-key.nvim

No keymaps (leader popup is automatic).

### lualine.nvim

No keymaps.

### catppuccin.nvim

No keymaps (colorschemes: `catppuccin-latte`, `catppuccin-frappe`, `catppuccin-macchiato`, `catppuccin-mocha`).

### tokyonight.nvim

No keymaps (colorschemes: `tokyonight-day`, `tokyonight-moon`, `tokyonight-night`, `tokyonight-storm`).

### solarized-osaka.nvim

No keymaps (colorschemes: `solarized-osaka`, `solarized-osaka-light`, `solarized-osaka-vivid`).

### mason.nvim

No keymaps (commands: `:Mason`, `:MasonToolsInstall`, `:MasonToolsUpdate`).

### nvim-lspconfig

No custom keymaps; LSP built-in defaults are listed under Neovim built-in keymaps.

### conform.nvim

No keymaps (format-on-save enabled; "Format buffer" is an unmapped action).

### nvim-lint

No keymaps (linting triggers on `BufWritePost`, `BufReadPost`, `InsertLeave`).

### nvim-treesitter

No keymaps (commands: `:TSInstall`, `:TSUpdate`, `:TSUninstall`).

### blink.cmp

Keymaps from the `enter` preset (insert mode):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<CR>` | i | Accept selected item | Falls back to newline when menu is closed |
| `<C-space>` | i | Show menu / toggle documentation | |
| `<C-e>` | i | Hide menu | Falls back to default mapping |
| `<Up>` / `<Down>` | i | Select previous / next item | |
| `<C-p>` / `<C-n>` | i | Select previous / next item | |
| `<Tab>` / `<S-Tab>` | i | Next / previous snippet placeholder | |
| `<C-b>` / `<C-f>` | i | Scroll documentation up / down | |
| `<C-k>` | i | Show / hide signature help | |

### friendly-snippets

No keymaps (snippets are auto-loaded by blink.cmp; use blink's `<Tab>`/`<S-Tab>` to jump in snippets).

### render-markdown.nvim

No keymaps (commands: `:RenderMarkdown toggle` / `:RenderMarkdown buf_toggle`; toggle action unmapped).

## Neovim built-in keymaps

### LSP defaults

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `K` | n | Hover | Buffer-local on attached LSP buffers |
| `gra` | n | Code action | |
| `gri` | n | Implementation | |
| `grn` | n | Rename | |
| `grr` | n | References | |
| `grt` | n | Type definition | |
| `grx` | n | Run codelens | |
| `gO` | n | Document symbol | |
| `<C-s>` | i | Signature help | |

### Diagnostics

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `[d` | n | Previous diagnostic | |
| `]d` | n | Next diagnostic | |
| `[D` | n | First diagnostic | |
| `]D` | n | Last diagnostic | |

## Unmapped actions

| Action | Plugin | Keymap | Notes |
| --- | --- | --- | --- |
| Toggle Markdown rendering | render-markdown.nvim | | `:RenderMarkdown toggle` |
| Format buffer | conform.nvim | | Format-on-save is enabled |
| Go to definition | nvim-lspconfig | | `gd` is not a 0.13 default |
| Go to declaration | nvim-lspconfig | | |
| Go to type definition | nvim-lspconfig | | |
| Open file picker | Snacks.nvim | | `Snacks.picker.files()` |
| Live grep | Snacks.nvim | | `Snacks.picker.grep()` |
| File explorer | Snacks.nvim | | `Snacks.explorer()` |
| Open Lazygit | Snacks.nvim | | `Snacks.lazygit()` |
