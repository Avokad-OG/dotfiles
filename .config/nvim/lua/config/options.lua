-- Options are automatically loaded before lazy.nvim startup.
require("config.remote_clipboard").setup()

vim.opt.relativenumber = false
vim.g.autoformat = true

-- Mason-installed tools live in mason/bin; nvim-lint can fire before Mason's
-- lazy setup prepends this directory, and GUI-launched nvim may have a
-- minimal PATH. Add it eagerly so linters are always spawnable.
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
if vim.fn.isdirectory(mason_bin) == 1 then
  vim.env.PATH = mason_bin .. ":" .. vim.env.PATH
end
