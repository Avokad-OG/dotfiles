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

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype)
    if not lang then
      return
    end
    local ok = pcall(vim.treesitter.language.add, lang)
    if not ok then
      return
    end
    vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    pcall(vim.treesitter.start, ev.buf)
  end,
})

local function install_parsers()
  if vim.fn.executable("tree-sitter") ~= 1 then
    return false
  end
  require("nvim-treesitter").install(parsers)
  return true
end

if not install_parsers() then
  vim.api.nvim_create_autocmd("User", {
    pattern = "MasonToolsUpdateCompleted",
    once = true,
    callback = install_parsers,
  })
end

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
