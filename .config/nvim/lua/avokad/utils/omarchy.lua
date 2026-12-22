-- Omarchy theme bridge: apply the desktop theme's palette in Neovim and follow
-- live theme switches. Omarchy renders ~/.config/omarchy/themed/
-- avokad-nvim.lua.tpl into the active theme directory on every
-- `omarchy theme set`; this module reads that table, applies it with
-- mini.base16 and watches the state directory so an open editor recolors with
-- the theme. Other systems have no palette file: setup() returns false and the
-- saved-colorscheme flow stays in charge.

local M = {}

local uv = vim.uv or vim.loop

-- File Omarchy renders from the avokad-nvim.lua.tpl user template.
local PALETTE_FILE = "avokad-nvim.lua"

-- Active theme directory: Omarchy 4 keeps its state under ~/.local/state,
-- Omarchy 3 under ~/.config.
local THEME_DIRS = {
  "~/.local/state/omarchy/current/theme",
  "~/.config/omarchy/current/theme",
}

-- Colorscheme name reported while the Omarchy palette is active.
local SCHEME = "omarchy"

-- Directory of the active theme, or nil when this is not an Omarchy system.
local function theme_dir()
  for _, path in ipairs(THEME_DIRS) do
    local dir = vim.fn.expand(path)
    if vim.fn.isdirectory(dir) == 1 then
      return dir
    end
  end
end

-- Read the rendered palette file; nil when there is nothing to apply.
local function read_palette()
  local dir = theme_dir()
  if not dir then
    return nil
  end
  local file = dir .. "/" .. PALETTE_FILE
  if vim.fn.filereadable(file) ~= 1 then
    return nil
  end
  local chunk = loadfile(file)
  if not chunk then
    return nil
  end
  local ok, palette = pcall(chunk)
  if not ok or type(palette) ~= "table" or type(palette.palette) ~= "table" then
    return nil
  end
  return palette
end

-- Apply the rendered Omarchy palette. Returns false when there is none.
local function apply()
  local palette = read_palette()
  if not palette then
    return false
  end

  -- Light themes flip Vim's own default highlight links too; set the flag
  -- before naming the scheme so the background change cannot re-run it.
  if palette.mode == "light" or palette.mode == "dark" then
    vim.o.background = palette.mode
  end

  local ok, base16 = pcall(require, "mini.base16")
  if not ok then
    return false
  end
  base16.setup({ palette = palette.palette })

  -- mini.base16 applies its highlight groups directly and leaves
  -- vim.g.colors_name unset; name the scheme and announce it so plugin
  -- ColorScheme handlers (lualine, ...) refresh like for any other theme.
  vim.g.colors_name = SCHEME
  vim.api.nvim_exec_autocmds("ColorScheme", { pattern = SCHEME, modeline = false })
  return true
end

-- Follow theme switches: Omarchy rebuilds the theme directory and rewrites
-- theme.name/theme.generation inside .../omarchy/current. One switch produces
-- a burst of fs events, so debounce them into a single re-apply.
local function watch()
  local dir = theme_dir()
  if not dir then
    return
  end
  local current = vim.fn.fnamemodify(dir, ":h")

  local timer = uv.new_timer()
  local handle = uv.new_fs_event()
  if not (timer and handle) then
    return
  end

  local function on_event()
    timer:stop()
    timer:start(300, 0, vim.schedule_wrap(apply))
  end

  handle:start(current, {}, vim.schedule_wrap(on_event))
end

-- Apply the Omarchy theme at startup and watch for switches. Returns true when
-- an Omarchy palette was applied, so the caller skips the saved-colorscheme
-- restore. Non-Omarchy systems return false.
function M.setup()
  if not apply() then
    return false
  end
  watch()
  return true
end

return M
