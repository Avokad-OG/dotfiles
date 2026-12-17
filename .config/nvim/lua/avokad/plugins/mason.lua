-- Mason: installs LSP servers, linters and formatters into stdpath("data")/mason.
require("mason").setup()

-- Return a condition function that is true only when the runtime tool exists;
-- used below to skip C# (.NET) and SQL (Go) tools instead of failing on machines
-- without those runtimes.
local function has(tool)
  return function()
    return vim.fn.executable(tool) == 1
  end
end

-- mason-tool-installer keeps this list installed on startup.
require("mason-tool-installer").setup({
  ensure_installed = {
    -- LSP servers
    "bash-language-server",
    { "csharp-language-server", condition = has("dotnet") },
    "css-lsp",
    "html-lsp",
    "json-lsp",
    "lemminx",
    "lua-language-server",
    "marksman",
    { "sqls", condition = has("go") },

    -- Linters
    "eslint_d",
    "htmlhint",
    "jsonlint",
    "markdownlint-cli2",
    "shellcheck",

    -- Formatters
    { "csharpier", condition = has("dotnet") },
    "prettierd",
    "shfmt",
    "stylua",
    "xmlformatter",

    -- Compiler used by nvim-treesitter to build parsers
    "tree-sitter-cli",
  },
  -- Install missing tools automatically at startup; never silently auto-update.
  run_on_start = true,
  auto_update = false,
})
