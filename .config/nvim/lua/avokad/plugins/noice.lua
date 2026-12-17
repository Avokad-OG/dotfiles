-- Noice.nvim: prettier floating command line, top-aligned with Snacks input
-- and picker select. Messages/notifications remain with Snacks.notifier and
-- the completion popup remains with blink.cmp.

require("noice").setup({
  -- Render the command line in a floating popup (default view).
  cmdline = {
    enabled = true,
    view = "cmdline_popup",
  },
  -- Keep Neovim messages and Snacks.notifier unchanged.
  messages = { enabled = false },
  notify = { enabled = false },
  -- Keep blink.cmp as the completion menu provider.
  popupmenu = { enabled = false },
  -- Keep Neovim's built-in LSP UI (hover, signature, progress, messages).
  lsp = {
    progress = { enabled = false },
    hover = { enabled = false },
    signature = { enabled = false },
    message = { enabled = false },
  },
  -- Match Snacks input/select: 60 content columns, centered at the top row.
  views = {
    cmdline_popup = {
      position = { row = 3, col = "50%" },
      size = { width = 60, height = "auto", min_width = 60 },
    },
  },
})
