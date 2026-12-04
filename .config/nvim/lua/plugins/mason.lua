-- Tools auto-installed by Mason on a fresh machine.
-- luacheck is installed outside Mason (Homebrew on macOS and LuaRocks on
-- Linux) because Mason's build is incompatible with Lua 5.5.
--
-- Everything that needs a language runtime outside Neovim (Node, .NET or
-- Python) is requested only when that runtime is on PATH, so a machine
-- without it installs the native binaries and skips the rest instead of
-- logging one failed install per tool.
local function has(exe)
  return vim.fn.executable(exe) == 1
end

local ensure_installed = {
  -- LSP servers
  "lemminx",
  "marksman",
  -- lua-language-server is installed by LazyVim's lsp setup.
  -- Linters
  "shellcheck",
}

if has("node") then
  vim.list_extend(ensure_installed, {
    -- LSP servers
    "bash-language-server",
    "css-lsp",
    "html-lsp",
    "json-lsp",
    -- Formatters (stylua and shfmt are already LazyVim defaults.)
    "prettierd",
    -- Linters
    "eslint_d",
    "htmlhint",
    "jsonlint",
    "markdownlint-cli2",
  })
end

-- csharpier is not here: it is a NuGet tool, installed by the dotfiles installer
-- into ~/.local/bin, because Mason never settles that package.

-- Mason's pypi packages build a virtualenv, and on Debian/Ubuntu `ensurepip`
-- ships in the python3-venv package: without it the install fails. One probe
-- per startup, and only when python3 exists at all.
local python_can_build_venv = false
if has("python3") then
  vim.fn.system({ "python3", "-c", "import ensurepip" })
  python_can_build_venv = vim.v.shell_error == 0
end

if python_can_build_venv then
  table.insert(ensure_installed, "xmlformatter")
end

return {
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = ensure_installed,
    },
  },
}
