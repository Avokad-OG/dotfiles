-- nvim-treesitter (main branch API): installs parsers and enables highlighting
-- plus Treesitter-based indentation per buffer when a parser is available.

-- Parsers installed for the languages this config edits.
local parsers = {
  "bash",
  "c",
  "c_sharp",
  "cmake",
  "cpp",
  "css",
  "diff",
  "gitignore",
  "graphql",
  "html",
  "http",
  "java",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "luadoc",
  "luap",
  "markdown",
  "markdown_inline",
  "php",
  "printf",
  "python",
  "query",
  "regex",
  "rust",
  "scss",
  "sql",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
}

local group = vim.api.nvim_create_augroup("AvokadTreesitter", { clear = true })

-- Enable Treesitter highlighting and indentation for buffers whose parser exists.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  callback = function(ev)
    -- Map the buffer filetype to its parser language; skip unsupported filetypes.
    local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype)
    if not lang then
      return
    end
    -- Skip buffers whose parser is not installed yet.
    local ok = pcall(vim.treesitter.language.add, lang)
    if not ok then
      return
    end
    -- Use Treesitter indentation and start syntax highlighting.
    vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    pcall(vim.treesitter.start, ev.buf)
  end,
})

-- Install missing parsers when the tree-sitter CLI is available.
local function install_parsers()
  if vim.fn.executable("tree-sitter") ~= 1 then
    return false
  end
  require("nvim-treesitter").install(parsers)
  return true
end

if not install_parsers() then
  -- The CLI is installed by Mason on first startup; retry when that finishes.
  vim.api.nvim_create_autocmd("User", {
    pattern = "MasonToolsUpdateCompleted",
    once = true,
    callback = install_parsers,
  })
end

-- Keep parsers in sync when vim.pack installs or updates nvim-treesitter.
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    if
      ev.data.spec.name == "nvim-treesitter"
      and (ev.data.kind == "install" or ev.data.kind == "update")
      and vim.fn.executable("tree-sitter") == 1
    then
      vim.cmd("TSUpdate")
    end
  end,
})
