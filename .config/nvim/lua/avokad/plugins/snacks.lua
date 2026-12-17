-- Snacks.nvim: picker, explorer, notifications, statuscolumn, indent guides,
-- word references, input prompt and lazygit integration (smooth scroll off).

require("snacks").setup({
  -- File/grep/explorer sources include hidden files.
  picker = {
    enabled = true,
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
      explorer = { hidden = true },
      -- vim.ui.select: same top row and 60-column width as vim.ui.input.
      select = {
        layout = {
          preset = "select",
          layout = { row = 2, width = 62, min_width = 62 },
        },
      },
    },
  },
  -- File tree explorer.
  explorer = { enabled = true },
  -- Notification toasts instead of :messages.
  notifier = { enabled = true },
  -- Status column showing signs and git/diagnostic indicators.
  statuscolumn = { enabled = true },
  -- Indent guide lines and highlighted scope.
  indent = { enabled = true },
  -- Highlight LSP references to the word under the cursor.
  words = { enabled = true },
  -- vim.ui.input provider (top-aligned with picker select and Noice cmdline).
  input = { enabled = true, win = { width = 62 } },
  -- Lazygit floating window (default configure = true syncs its theme + nvim-remote).
  lazygit = { enabled = true },
  -- Smooth scrolling disabled.
  scroll = { enabled = false },
})
