-- Snacks.nvim: picker, explorer, notifications, statuscolumn, indent guides,
-- word references, input prompt, lazygit integration and the start dashboard
-- (smooth scroll off).

local snacks = require("snacks")

-- Keep notification backgrounds opaque: the default 5% blend lets underlying
-- text show through the spaces in noice-routed notification toasts.
-- Registered before setup so the notifier module keeps this override.
snacks.config.style("notification", { wo = { winblend = 0 } })

snacks.setup({
  -- Start dashboard when Neovim opens with no file arguments. Custom sections
  -- avoid the default startup section (needs lazy.nvim) and the lazy-only
  -- session detection; recent files are scoped to the launch directory.
  dashboard = {
    enabled = true,
    sections = {
      { section = "header" },
      { icon = " ", title = "Keymaps", section = "keys", padding = 1, indent = 2 },
      { icon = " ", title = "Recent Files", section = "recent_files", cwd = true, limit = 8, padding = 1, indent = 2 },
      { icon = " ", title = "Projects", section = "projects", limit = 5, padding = 1, indent = 2 },
    },
    preset = {
      -- Only actions that exist in this config; the default preset includes
      -- lazy.nvim and session actions we do not use. Restore Session calls
      -- persistence directly because Snacks' session plugin detection requires
      -- lazy.nvim and cannot see vim.pack plugins.
      keys = {
        { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
        { icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
        { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
        { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
        { icon = " ", key = "s", desc = "Restore Session", action = ":lua require('persistence').load()" },
        { icon = " ", key = "q", desc = "Quit", action = ":qa" },
      },
    },
  },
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
