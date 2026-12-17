-- lualine.nvim: statusline at the bottom of the window. Hide it on the Snacks
-- dashboard so the start screen stays uncluttered (same approach as LazyVim).
require("lualine").setup({
  options = {
    disabled_filetypes = {
      statusline = { "snacks_dashboard" },
    },
  },
})
