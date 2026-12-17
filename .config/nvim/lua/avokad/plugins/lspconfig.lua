-- Enable the LSP servers installed by Mason. Neovim's built-in LSP keymaps
-- (K, gra, grn, grr, gO, [d/]d, ...) are used; per-server overrides belong in
-- after/lsp/<server>.lua.
vim.lsp.enable({
  "bashls", -- bash/sh
  "csharp_ls", -- C#
  "cssls", -- CSS
  "html", -- HTML
  "jsonls", -- JSON
  "lemminx", -- XML
  "lua_ls", -- Lua
  "marksman", -- Markdown
  "sqls", -- SQL
})
