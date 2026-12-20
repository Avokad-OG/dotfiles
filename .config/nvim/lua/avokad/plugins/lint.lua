-- nvim-lint: run Mason-installed linters and report results as diagnostics.
local lint = require("lint")

-- Path to the user-owned ESLint bundled inside Mason's eslint_d package.
-- Used to avoid Debian's root-owned /usr/share/nodejs/eslint (v6.4.0), which
-- eslint_d otherwise resolves and then fails to use ("Timed out waiting for config").
local bundled_eslint = vim.fn.stdpath("data") .. "/mason/packages/eslint_d/node_modules/eslint_d"

-- Point eslint_d at a user-owned ESLint: prefer the project's local copy when
-- present, otherwise use the bundled one.
local function configure_eslint_d()
  local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:h")
  local has_local = dir ~= "" and vim.fs.find("node_modules/eslint/package.json", { upward = true, path = dir })[1] ~= nil
  if has_local or vim.fn.isdirectory(bundled_eslint) == 0 then
    lint.linters.eslint_d.env = nil
  else
    lint.linters.eslint_d.env = { ESLINT_D_ROOT = bundled_eslint }
  end
end

-- Linter(s) per filetype.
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
  lua = { "luacheck" },
}

-- Use the installer-linked global markdownlint config when it is present.
local markdownlint_config = vim.fn.expand("~/.markdownlint-cli2.jsonc")
if vim.fn.filereadable(markdownlint_config) == 1 then
  lint.linters["markdownlint-cli2"].args = { "--config", markdownlint_config, "-" }
end

-- Run linters after saving, after the filetype is set on open, and when leaving
-- insert mode. (`FileType` runs after filetype detection, so opening a buffer lints.)
local group = vim.api.nvim_create_augroup("AvokadLint", { clear = true })
vim.api.nvim_create_autocmd({ "BufWritePost", "FileType", "InsertLeave" }, {
  group = group,
  callback = function()
    configure_eslint_d()
    lint.try_lint()
  end,
})
