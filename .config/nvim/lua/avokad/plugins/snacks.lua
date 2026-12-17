require("snacks").setup({
  picker = {
    enabled = true,
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
    },
  },
  explorer = { enabled = true },
  notifier = { enabled = true },
  statuscolumn = { enabled = true },
  indent = { enabled = true },
  words = { enabled = true },
  input = { enabled = true },
  lazygit = { enabled = true },
  scroll = { enabled = false },
})
