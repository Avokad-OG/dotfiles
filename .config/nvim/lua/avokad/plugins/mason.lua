-- Mason: installs its own LSP servers, linters and formatters into stdpath("data")/mason.
-- C#/SQL tools are installer-owned (neovim-dotnet.sh / neovim.sh), not Mason-owned.
require("mason").setup()

-- mason-tool-installer keeps this list installed on startup.
require("mason-tool-installer").setup({
  ensure_installed = {
    -- LSP servers
    "bash-language-server",
    "css-lsp",
    "html-lsp",
    "json-lsp",
    "lemminx",
    "lua-language-server",
    "marksman",

    -- Linters
    "eslint_d",
    "htmlhint",
    "jsonlint",
    "markdownlint-cli2",
    "shellcheck",

    -- Formatters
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
