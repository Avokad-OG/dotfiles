-- Linters configured for the tools installed via Mason.
--
-- nvim-lint runs a linter's command directly, so a linter that was never
-- installed (no Node, no LuaRocks) fails with ENOENT on every lint pass.
-- Each filetype is therefore wired only when its linter is on PATH.
local function has(exe)
  return vim.fn.executable(exe) == 1
end

local linters_by_ft = {
  sh = { "shellcheck" },
  zsh = { "shellcheck" },
}

if has("eslint_d") then
  linters_by_ft.javascript = { "eslint_d" }
  linters_by_ft.javascriptreact = { "eslint_d" }
  linters_by_ft.typescript = { "eslint_d" }
  linters_by_ft.typescriptreact = { "eslint_d" }
end

if has("htmlhint") then
  linters_by_ft.html = { "htmlhint" }
end

if has("jsonlint") then
  linters_by_ft.json = { "jsonlint" }
end

if has("markdownlint-cli2") then
  linters_by_ft.markdown = { "markdownlint-cli2" }
end

-- luacheck installed outside Mason (Homebrew on macOS, LuaRocks on Linux)
if has("luacheck") then
  linters_by_ft.lua = { "luacheck" }
end

return {
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters = {
        -- markdownlint-cli2 only auto-discovers config in the directory it's
        -- launched from (nvim's CWD), so a config in ~/ is silently ignored
        -- when editing files in other projects. Pass it explicitly instead.
        ["markdownlint-cli2"] = {
          args = { "--config", vim.fn.expand("~/.markdownlint-cli2.jsonc"), "-" },
        },
      },
      linters_by_ft = linters_by_ft,
    },
  },
}
