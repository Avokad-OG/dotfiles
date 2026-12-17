-- roslyn.nvim: C# language server with solution/project discovery.
-- Its plugin file enables the "roslyn" LSP client on load; skip that file when
-- the server is absent so vm/pi profiles keep C# buffers free of startup errors.
if vim.fn.executable("roslyn-language-server") == 1 then
  require("roslyn").setup({})
else
  vim.g.loaded_roslyn_plugin = true
end
