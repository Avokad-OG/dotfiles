local gh = function(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  { src = gh("folke/snacks.nvim") },
  { src = gh("folke/which-key.nvim") },
  { src = gh("nvim-lualine/lualine.nvim") },
  { src = gh("folke/flash.nvim") },
  { src = gh("nvim-mini/mini.ai") },
  { src = gh("nvim-mini/mini.surround") },
  { src = gh("nvim-mini/mini.pairs") },
  { src = gh("nvim-mini/mini.diff") },
  { src = gh("nvim-mini/mini.move") },
  { src = gh("nvim-mini/mini.splitjoin") },
  { src = gh("nvim-mini/mini.icons") },
  { src = gh("catppuccin/nvim"), name = "catppuccin" },
  { src = gh("folke/tokyonight.nvim") },
  { src = gh("craftzdog/solarized-osaka.nvim") },
})

local theme = require("avokad.utils.theme")
theme.setup()

require("avokad.plugins.snacks")
require("avokad.plugins.which-key")
require("avokad.plugins.lualine")
require("avokad.plugins.flash")
require("avokad.plugins.mini-ai")
require("avokad.plugins.mini-surround")
require("avokad.plugins.mini-pairs")
require("avokad.plugins.mini-diff")
require("avokad.plugins.mini-move")
require("avokad.plugins.mini-splitjoin")
require("avokad.plugins.mini-icons")
require("avokad.plugins.catppuccin")
require("avokad.plugins.tokyonight")
require("avokad.plugins.solarized-osaka")

if not theme.apply() then
  vim.cmd.colorscheme("catppuccin-macchiato")
end
