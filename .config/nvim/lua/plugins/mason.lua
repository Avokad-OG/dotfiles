-- Tools auto-installed by Mason on a fresh machine.
--
-- Everything listed here ships as a prebuilt binary, so no Node, Python, .NET
-- or Lua toolchain is needed to run it. stylua, shfmt, lua-language-server and
-- tree-sitter-cli are installed by LazyVim's own setup.
return {
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        -- LSP servers
        "lemminx",
        "marksman",
        -- Linters
        "shellcheck",
      },
    },
  },
}
