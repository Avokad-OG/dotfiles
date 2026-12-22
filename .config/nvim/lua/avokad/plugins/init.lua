-- Plugin declarations and setup order.
-- vim.pack.add installs/clones any missing plugin on first start, so a fresh
-- machine only needs this config plus git and network.

local gh = function(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  -- UI, statusline and which-key help
  { src = gh("folke/snacks.nvim") },
  -- Command-line popup UI; nui.nvim is Noice's required dependency.
  { src = gh("MunifTanjim/nui.nvim") },
  { src = gh("folke/noice.nvim") },
  { src = gh("folke/which-key.nvim") },
  { src = gh("nvim-lualine/lualine.nvim") },
  -- Auto-save editing sessions per directory/branch on exit.
  { src = gh("folke/persistence.nvim") },

  -- Motions and editing helpers
  { src = gh("folke/flash.nvim") },
  { src = gh("nvim-mini/mini.ai") },
  { src = gh("nvim-mini/mini.surround") },
  { src = gh("nvim-mini/mini.pairs") },
  { src = gh("nvim-mini/mini.diff") },
  { src = gh("nvim-mini/mini.move") },
  { src = gh("nvim-mini/mini.splitjoin") },
  { src = gh("nvim-mini/mini.icons") },

  -- Colorschemes (all flavors selectable via <leader>uC). mini.base16 is the
  -- palette engine for the Omarchy theme bridge (avokad.utils.omarchy).
  { src = gh("catppuccin/nvim"), name = "catppuccin" },
  { src = gh("folke/tokyonight.nvim") },
  { src = gh("craftzdog/solarized-osaka.nvim") },
  { src = gh("nvim-mini/mini.base16") },

  -- LSP, tool installer, formatting, linting and treesitter
  { src = gh("mason-org/mason.nvim") },
  { src = gh("WhoIsSethDaniel/mason-tool-installer.nvim") },
  { src = gh("neovim/nvim-lspconfig") },
  { src = gh("seblyng/roslyn.nvim") },
  { src = gh("stevearc/conform.nvim") },
  { src = gh("mfussenegger/nvim-lint") },
  { src = gh("nvim-treesitter/nvim-treesitter") },

  -- Completion and snippets
  -- blink.cmp: main is the breaking v2 under development; stay on stable v1
  -- branch until v2 is stable (per its README warning).
  { src = gh("saghen/blink.cmp"), version = "v1" },
  { src = gh("rafamadriz/friendly-snippets") },

  -- Markdown rendering
  { src = gh("MeanderingProgrammer/render-markdown.nvim") },
}, { confirm = false })

-- Record colorscheme changes before any colorscheme is applied.
local theme = require("avokad.utils.theme")
theme.setup()

-- Per-plugin configuration files (same order as above); colorscheme plugins
-- are grouped together in themes.lua.
require("avokad.plugins.snacks")
require("avokad.plugins.nui")
require("avokad.plugins.noice")
require("avokad.plugins.which-key")
require("avokad.plugins.lualine")
require("avokad.plugins.persistence")
require("avokad.plugins.flash")
require("avokad.plugins.mini-ai")
require("avokad.plugins.mini-surround")
require("avokad.plugins.mini-pairs")
require("avokad.plugins.mini-diff")
require("avokad.plugins.mini-move")
require("avokad.plugins.mini-splitjoin")
require("avokad.plugins.mini-icons")
require("avokad.plugins.themes")
require("avokad.plugins.mason")
require("avokad.plugins.lspconfig")
require("avokad.plugins.roslyn")
require("avokad.plugins.conform")
require("avokad.plugins.lint")
require("avokad.plugins.treesitter")
require("avokad.plugins.friendly-snippets")
require("avokad.plugins.blink")
require("avokad.plugins.render-markdown")

-- The Omarchy desktop theme owns the colorscheme when its rendered palette is
-- present; elsewhere restore the last picked colorscheme, falling back to
-- Catppuccin Macchiato.
if not require("avokad.utils.omarchy").setup() then
  if not theme.apply() then
    vim.cmd.colorscheme("catppuccin-macchiato")
  end
end
