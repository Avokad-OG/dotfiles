local lint = require("lint")

local bundled_eslint = vim.fn.stdpath("data") .. "/mason/packages/eslint_d/node_modules/eslint_d"

local function configure_eslint_d()
  local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:h")
  local has_local = dir ~= "" and vim.fs.find("node_modules/eslint/package.json", { upward = true, path = dir })[1] ~= nil
  if has_local or vim.fn.isdirectory(bundled_eslint) == 0 then
    lint.linters.eslint_d.env = nil
  else
    lint.linters.eslint_d.env = { ESLINT_D_ROOT = bundled_eslint }
  end
end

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
    configure_eslint_d()
    lint.try_lint()
  end,
})
