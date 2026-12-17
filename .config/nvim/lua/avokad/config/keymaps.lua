local search_replace = require("avokad.utils.search_replace")
local markdown_callout = require("avokad.utils.markdown_callout")

vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit insert mode with jk" })

vim.keymap.set("n", "<leader>rr", function()
  search_replace.normal(false)
end, { desc = "Search and replace (no confirm)" })

vim.keymap.set("n", "<leader>rc", function()
  search_replace.normal(true)
end, { desc = "Search and replace (confirm)" })

vim.keymap.set("x", "<leader>rr", function()
  search_replace.visual(false)
end, { desc = "Search and replace selection (no confirm)" })

vim.keymap.set("x", "<leader>rc", function()
  search_replace.visual(true)
end, { desc = "Search and replace selection (confirm)" })

vim.keymap.set("n", "<leader>mc", markdown_callout.insert, { desc = "Insert Markdown callout" })
vim.keymap.set("x", "<leader>mc", markdown_callout.wrap_selection, {
  desc = "Wrap selection in Markdown callout",
})

vim.keymap.set("n", "<leader>uC", function()
  require("snacks").picker.colorschemes()
end, { desc = "Colorschemes" })
