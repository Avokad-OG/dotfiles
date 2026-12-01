-- Extra tree-sitter parsers on top of LazyVim's default list
-- (LazyVim sets opts_extend, so ensure_installed here ADDS to its list).
--
-- sql: LazyVim's defaults include the markdown and markdown_inline parsers,
-- which split fenced code blocks out of markdown; the `sql` parser is what
-- parses the contents of ```sql fences. Without it those blocks render as
-- plain text. Tree-sitter only parses and highlights them — LSP clients attach
-- per filetype, so no SQL language server is implied by this parser.
return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = { "sql" },
    },
  },
}
