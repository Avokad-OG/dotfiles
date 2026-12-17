-- Custom keymaps, grouped in the same order as keymaps.md.
-- Core keymaps come first, then keymaps owned by a plugin.

local search_replace = require("avokad.utils.search_replace")
local markdown_callout = require("avokad.utils.markdown_callout")

-- Core keymaps

-- General
vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit insert mode (<Esc>)" })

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

vim.keymap.set("n", "<leader>uC", function()
  require("snacks").picker.colorschemes()
end, { desc = "Colorscheme picker" })
