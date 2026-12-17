-- Noice.nvim: prettier floating command line, top-aligned with Snacks input
-- and picker select. All Neovim messages are routed to the notify view, which
-- displays them through Snacks.notifier (vim.notify). The completion popup
-- remains with blink.cmp.

require("noice").setup({
  -- Render the command line in a floating popup (default view).
  cmdline = {
    enabled = true,
    view = "cmdline_popup",
  },
  -- Display all messages (echo, print, errors, warnings, search count, LSP
  -- messages) as notifications in the Snacks notifier.
  messages = {
    enabled = true,
    view = "notify",
    view_error = "notify",
    view_warn = "notify",
    view_history = "messages",
    view_search = "notify",
  },
  -- Keep vim.notify as Snacks.notifier; Noice only renders notification messages.
  notify = { enabled = false },
  -- Keep blink.cmp as the completion menu provider.
  popupmenu = { enabled = false },
  -- Keep Neovim's built-in LSP hover/signature/progress UI.
  lsp = {
    progress = { enabled = false },
    hover = { enabled = false },
    signature = { enabled = false },
    message = { enabled = true, view = "notify" },
  },
  -- Match Snacks input/select: 60 content columns, centered at the top row.
  views = {
    cmdline_popup = {
      position = { row = 3, col = "50%" },
      size = { width = 60, height = "auto", min_width = 60 },
    },
  },
})
