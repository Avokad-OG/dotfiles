-- conform.nvim: format files on save using Mason-installed formatters.
require("conform").setup({
  -- Formatter(s) per filetype.
  formatters_by_ft = {
    javascript = { "prettierd" },
    javascriptreact = { "prettierd" },
    typescript = { "prettierd" },
    typescriptreact = { "prettierd" },
    json = { "prettierd" },
    jsonc = { "prettierd" },
    css = { "prettierd" },
    scss = { "prettierd" },
    less = { "prettierd" },
    html = { "prettierd" },
    markdown = { "prettierd" },
    yaml = { "prettierd" },
    graphql = { "prettierd" },
    cs = { "csharpier" },
    xml = { "xmlformatter" },
    lua = { "stylua" },
    sh = { "shfmt" },
  },
  -- Format synchronously on save; fall back to LSP formatting when no formatter matches.
  format_on_save = { timeout_ms = 1000, lsp_format = "fallback" },
})
