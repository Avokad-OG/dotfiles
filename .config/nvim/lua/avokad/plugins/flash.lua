-- flash.nvim: jump/search motions with labels; keymaps are set explicitly below.

require("flash").setup({})

local map = vim.keymap.set

-- `s`: jump to any visible character; works in normal, visual and operator-pending.
map({ "n", "x", "o" }, "s", function()
  require("flash").jump()
end, { desc = "Flash" })

-- `S`: select/jump to a Treesitter node.
map({ "n", "o", "x" }, "S", function()
  require("flash").treesitter()
end, { desc = "Flash Treesitter" })

-- `r` in operator-pending: remote flash (move cursor to a distant target).
map("o", "r", function()
  require("flash").remote()
end, { desc = "Remote Flash" })

-- `R`: Treesitter search, selecting nodes matching the query.
map({ "o", "x" }, "R", function()
  require("flash").treesitter_search()
end, { desc = "Treesitter Search" })

-- <C-s> in command-line mode: toggle Flash search inside the cmdline.
map("c", "<C-s>", function()
  require("flash").toggle()
end, { desc = "Toggle Flash Search" })
