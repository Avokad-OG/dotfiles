require("mason").setup()

local function has(tool)
  return function()
    return vim.fn.executable(tool) == 1
  end
end

require("mason-tool-installer").setup({
  ensure_installed = {
    "bash-language-server",
    { "csharp-language-server", condition = has("dotnet") },
    "css-lsp",
    "html-lsp",
    "json-lsp",
    "lemminx",
    "lua-language-server",
    "marksman",
    { "sqls", condition = has("go") },
    "eslint_d",
    "htmlhint",
    "jsonlint",
    "markdownlint-cli2",
    "shellcheck",
    { "csharpier", condition = has("dotnet") },
    "prettierd",
    "shfmt",
    "stylua",
    "xmlformatter",
    "tree-sitter-cli",
  },
  run_on_start = true,
  auto_update = false,
})
