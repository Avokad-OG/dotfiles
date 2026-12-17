# Neovim keymaps

<!-- Source for the keymap cheatsheet website. Keep website-ready Markdown. -->

## Basic keymaps

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<Space>` | n/x/o | Leader | Map leader |
| `<leader>rr` | n/x | Search and replace (no confirm) | Literal search; visual prefills selection |
| `<leader>rc` | n/x | Search and replace (confirm) | Literal search; visual prefills selection |
| `<leader>mc` | n/x | Markdown callout insert/wrap | Markdown buffers only |
| `jk` | i | Exit insert mode (`<Esc>`) | |

## Plugin keymaps

### Theme picker

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>uC` | n | `Snacks.picker.colorschemes()` | Live preview; selection persists across sessions |
