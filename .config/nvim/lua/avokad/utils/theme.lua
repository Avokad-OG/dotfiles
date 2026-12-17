local M = {}

local state_file = vim.fn.stdpath("state") .. "/colorscheme"

local function save_colorscheme()
  local name = vim.g.colors_name
  if not name or name == "" then
    return
  end
  vim.fn.mkdir(vim.fn.fnamemodify(state_file, ":h"), "p")
  pcall(vim.fn.writefile, { name }, state_file)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("AvokadTheme", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = save_colorscheme,
  })
end

function M.apply()
  local content = vim.fn.filereadable(state_file) == 1 and vim.fn.readfile(state_file) or {}
  local name = vim.trim(content[1] or "")
  if name ~= "" then
    return pcall(vim.cmd.colorscheme, name)
  end
  return false
end

return M
