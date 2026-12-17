# Neovim keymaps

<!-- Source for the keymap cheatsheet website. Keep website-ready Markdown. -->

## Core keymaps

### General

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<Space>` | n/x/o | Leader | Map leader |
| `jk` | i | Exit insert mode (`<Esc>`) | |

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

## Neovim built-in keymaps

<!-- Populated as built-in workflows are relied on. -->

## Unmapped actions

| Action | Plugin | Keymap | Notes |
| --- | --- | --- | --- |
| Open file picker | Snacks.nvim | | `Snacks.picker.files()` |
| Live grep | Snacks.nvim | | `Snacks.picker.grep()` |
| File explorer | Snacks.nvim | | `Snacks.explorer()` |
| Open Lazygit | Snacks.nvim | | `Snacks.lazygit()` |
