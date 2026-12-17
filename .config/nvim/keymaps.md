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

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>uC` | n | Colorscheme picker | Live preview; selection persists across sessions |

## Neovim built-in keymaps

<!-- Populated as built-in workflows are relied on. -->

## Unmapped actions

<!-- Actions without a default keymap are listed here with a blank Keymap. -->
