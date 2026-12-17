-- roslyn.nvim: C# language server with solution/project discovery.
-- Its plugin file enables the "roslyn" LSP client on load; skip that file when
-- the server is absent so vm/pi profiles keep C# buffers free of startup errors.
-- Use Roslyn's own file watcher: Neovim's watcher reports an ENOENT notice for
-- the standard macOS SDK path (/usr/local/share/dotnet/packs), which does not
-- exist when the SDK lives in ~/.dotnet.
if vim.fn.executable("roslyn-language-server") == 1 then
  require("roslyn").setup({ filewatching = "roslyn" })
else
  vim.g.loaded_roslyn_plugin = true
end
