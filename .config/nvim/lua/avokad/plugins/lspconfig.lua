-- Enable LSP servers installed by the installer/Mason. Neovim's built-in LSP
-- keymaps (K, gra, grn, grr, gO, [d/]d, ...) are used; per-server overrides
-- belong in after/lsp/<server>.lua. C# is enabled by roslyn.nvim's plugin file.
local servers = {
  "bashls", -- bash/sh
  "cssls", -- CSS
  "html", -- HTML
  "jsonls", -- JSON
  "lemminx", -- XML
  "lua_ls", -- Lua
  "marksman", -- Markdown
}

-- The SQL server comes from an installer step and may legitimately be absent
-- (Linux arm64 has no sqls zip).
if vim.fn.executable("sqls") == 1 then
  table.insert(servers, "sqls")
end

vim.lsp.enable(servers)
