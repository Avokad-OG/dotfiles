-- C# via the Microsoft Roslyn language server (roslyn_ls), with csharp-ls
-- kept disabled. LazyVim installs and runs roslyn_ls through Mason (the
-- roslyn-language-server package); it only starts inside a project
-- (.sln/.csproj above the file).
--
-- LazyVim enables inlay hints for all LSP languages by default
-- (inlay_hints.enabled = true). For roslyn_ls these show lambda/parameter
-- name & type hints ("middleware:", "HttpContext context", "value:", ...)
-- as virtual text you can't place the cursor on, so exclude "cs" to keep
-- them OFF by default. <leader>uh (LazyVim's Snacks toggle) turns them on.

-- SQL via the sqls language server (sqls-server/sqls). The installer fetches the
-- official release binary into ~/.local/bin; enabling it here is what makes
-- nvim-lspconfig start it. lspconfig defaults restrict it to `sql`/`mysql`
-- buffers and a config.yml at the project root. Nvim only requires a
-- workspace for servers that opt in (workspace_required), so sqls also
-- attaches to standalone .sql files; database connections are defined in
-- sqls' config.yml when needed.

-- roslyn_ls is a .NET app, so it is enabled only when dotnet is on PATH:
-- enabling it without the runtime only produces a failed startup. sqls has no
-- runtime of its own — it is a Go binary the installer puts in ~/.local/bin,
-- and it is named by path so it does not depend on that being on PATH.
local function has(exe)
  return vim.fn.executable(exe) == 1
end

local has_dotnet = has("dotnet")
-- Named by path: the installer puts it in ~/.local/bin, which is not always on
-- PATH in a non-login shell.
local sqls_bin = vim.fn.expand("~/.local/bin/sqls")

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      inlay_hints = {
        exclude = { "cs" },
      },
      servers = {
        roslyn_ls = has_dotnet and {} or false,
        csharp_ls = false,
        -- mason = false keeps mason-lspconfig from asking Mason for its Go
        -- package, which would need a toolchain this repo never installs.
        sqls = has(sqls_bin) and { mason = false, cmd = { sqls_bin } } or false,
      },
    },
  },
}
