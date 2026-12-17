local lint = require("lint")

lint.linters_by_ft = {
  sh = { "shellcheck" },
  zsh = { "shellcheck" },
  javascript = { "eslint_d" },
  javascriptreact = { "eslint_d" },
  typescript = { "eslint_d" },
  typescriptreact = { "eslint_d" },
  html = { "htmlhint" },
  json = { "jsonlint" },
  markdown = { "markdownlint-cli2" },
}

local group = vim.api.nvim_create_augroup("AvokadLint", { clear = true })
vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
  group = group,
  callback = function()
    lint.try_lint()
  end,
})
