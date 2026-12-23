-- Custom keymaps, grouped in the same order as keymaps.md.
-- Core keymaps come first, then keymaps owned by a plugin.

local search_replace = require("avokad.utils.search_replace")
local markdown_callout = require("avokad.utils.markdown_callout")
local search_count = require("avokad.utils.search_count")

-- Core keymaps

-- General
-- Clear active search highlights on Esc in normal mode; no-op otherwise.
vim.keymap.set("n", "<Esc>", function()
  if vim.v.hlsearch == 1 then
    vim.cmd.nohlsearch()
    search_count.hide()
  end
end, { desc = "Clear search highlights" })

vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit insert mode (<Esc>)" })

-- Clipboard
-- The system clipboard is opt-in; plain y/p stay on Neovim's registers.
vim.keymap.set({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
vim.keymap.set({ "n", "x" }, "<leader>Y", '"+Y', { desc = "Yank line to system clipboard" })
vim.keymap.set({ "n", "x" }, "<leader>p", '"+p', { desc = "Paste from system clipboard" })
vim.keymap.set({ "n", "x" }, "<leader>P", '"+P', { desc = "Paste before from system clipboard" })

-- Windows
-- Normal mode only: Ctrl-H/J/K/L keep their editing/terminal meanings in
-- insert and terminal modes. <C-l> replaces Neovim 0.13's default CTRL-L
-- (clear search, remove multicursors, diffupdate, redraw).
vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Go to left window" })
vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Go to lower window" })
vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Go to upper window" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Go to right window" })

-- Diagnostics
vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Open diagnostic details" })

-- Search and replace
vim.keymap.set("n", "<leader>rc", function()
  search_replace.normal(true)
end, { desc = "Search and replace (confirm)" })

vim.keymap.set("x", "<leader>rc", function()
  search_replace.visual(true)
end, { desc = "Search and replace (confirm)" })

vim.keymap.set("n", "<leader>rr", function()
  search_replace.normal(false)
end, { desc = "Search and replace (no confirm)" })

vim.keymap.set("x", "<leader>rr", function()
  search_replace.visual(false)
end, { desc = "Search and replace (no confirm)" })

-- Markdown callouts
vim.keymap.set("n", "<leader>mc", markdown_callout.insert, { desc = "Insert/wrap Markdown callout" })
vim.keymap.set("x", "<leader>mc", markdown_callout.wrap_selection, {
  desc = "Insert/wrap Markdown callout",
})

-- Plugin keymaps

-- Snacks.nvim
-- Picker shortcuts: ;b buffers (list in normal mode; dd closes), ;f files
-- (input/insert mode), ;g live grep, ;k keymaps, ;n notifications.
vim.keymap.set("n", ";b", function()
  require("snacks").picker.buffers({ focus = "list" })
end, { desc = "Buffer picker" })

vim.keymap.set("n", ";f", function()
  require("snacks").picker.files({ focus = "input" })
end, { desc = "File picker" })

vim.keymap.set("n", ";g", function()
  require("snacks").picker.grep()
end, { desc = "Grep picker" })

vim.keymap.set("n", ";k", function()
  require("snacks").picker.keymaps()
end, { desc = "Keymap picker" })

vim.keymap.set("n", ";n", function()
  require("snacks").picker.notifications()
end, { desc = "Notification picker" })

vim.keymap.set("n", "<leader>e", function()
  require("snacks").explorer()
end, { desc = "File explorer" })

-- Lazygit: <leader>gg at the git root (falls back to cwd outside a repo),
-- <leader>gG in the current working directory.
vim.keymap.set("n", "<leader>gg", function()
  require("snacks").lazygit({ cwd = require("snacks").git.get_root() })
end, { desc = "Lazygit (root dir)" })

vim.keymap.set("n", "<leader>gG", function()
  require("snacks").lazygit()
end, { desc = "Lazygit (cwd)" })

vim.keymap.set("n", "<leader>uC", function()
  require("snacks").picker.colorschemes()
end, { desc = "Colorscheme picker" })

-- nvim-lspconfig
-- Go-to keymaps are buffer-local on LSP buffers so non-LSP buffers keep
-- Vim's built-in gd/gI behavior. Neovim's built-in gri (implementation)
-- remains available as well.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("AvokadLspKeymaps", { clear = true }),
  callback = function(ev)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "Go to definition" })
    vim.keymap.set("n", "gI", vim.lsp.buf.implementation, { buffer = ev.buf, desc = "Go to implementation" })
  end,
})

-- persistence.nvim
-- Manual session management: auto-save happens on exit; these restore or pick
-- sessions, or stop saving the current exit.
vim.keymap.set("n", "<leader>qd", function()
  require("persistence").stop()
end, { desc = "Don't save session on exit" })

vim.keymap.set("n", "<leader>ql", function()
  require("persistence").load({ last = true })
end, { desc = "Restore last session" })

vim.keymap.set("n", "<leader>qs", function()
  require("persistence").load()
end, { desc = "Restore session" })

vim.keymap.set("n", "<leader>qS", function()
  require("persistence").select()
end, { desc = "Select session" })

-- render-markdown.nvim
-- Toggle rendered Markdown globally; uses LazyVim's usual toggle group mapping.
vim.keymap.set("n", "<leader>um", "<cmd>RenderMarkdown toggle<CR>", {
  desc = "Toggle Markdown rendering",
})
