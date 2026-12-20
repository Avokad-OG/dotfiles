-- Noice.nvim: prettier floating command line, top-aligned with Snacks input
-- and picker select. Messages are routed to the notify view (Snacks.notifier /
-- vim.notify); search count is shown by avokad.utils.search_count as a
-- floating badge next to the focused match. The completion popup remains with
-- blink.cmp.

require("noice").setup({
  -- Render the command line in a floating popup (default view).
  cmdline = {
    enabled = true,
    view = "cmdline_popup",
  },
  -- Display messages (echo, print, errors, warnings, LSP messages) as
  -- notifications in the Snacks notifier; search count is handled separately.
  messages = {
    enabled = true,
    view = "notify",
    view_error = "notify",
    view_warn = "notify",
    view_history = "messages",
    view_search = false,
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
