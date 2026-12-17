-- Theme persistence: remember the chosen colorscheme across Neovim sessions.
-- The name is stored in stdpath("state")/colorscheme and restored at startup.

local M = {}

-- Path of the one-line file that stores the active colorscheme name.
local state_file = vim.fn.stdpath("state") .. "/colorscheme"

-- ColorScheme autocmd callback: save the newly activated colorscheme.
local function save_colorscheme()
  local name = vim.g.colors_name
  if not name or name == "" then
    return
  end
  vim.fn.mkdir(vim.fn.fnamemodify(state_file, ":h"), "p")
  pcall(vim.fn.writefile, { name }, state_file)
end

-- Start recording colorscheme changes; called before a colorscheme is loaded.
function M.setup()
  local group = vim.api.nvim_create_augroup("AvokadTheme", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = save_colorscheme,
  })
end

-- Restore the saved colorscheme; returns false when no valid saved choice exists.
function M.apply()
  local content = vim.fn.filereadable(state_file) == 1 and vim.fn.readfile(state_file) or {}
  local name = vim.trim(content[1] or "")
  if name ~= "" then
    -- pcall: a removed/renamed colorscheme falls back to the default.
    return pcall(vim.cmd.colorscheme, name)
  end
  return false
end

return M
