-- which-key.nvim: show pending keymaps in a floating window at the bottom-left
-- of the active window.
require("which-key").setup({
  win = {
    border = "rounded",
    -- Keep the float compact instead of spanning the whole pane.
    width = { min = 20, max = 60 },
    -- Keep the requested bottom-left position even if the cursor is nearby.
    no_overlap = false,
    -- Fallback position before the wrapper below anchors to the active window.
    col = 0,
    row = -1,
  },
})

-- which-key's win config is static and editor-relative, so there is no built-in
-- way to anchor it to the active window. Wrap its renderer: constrain the popup
-- to the active window size, render it, then move the float to the bottom-left
-- corner of that window (accounting for the 1-cell rounded border).
local config = require("which-key.config")
local view = require("which-key.view")
local render = view.show

view.show = function(...)
  local active = vim.api.nvim_get_current_win()
  local pos = vim.api.nvim_win_get_position(active)
  local height = vim.api.nvim_win_get_height(active)
  local width = vim.api.nvim_win_get_width(active)

  -- Outer popup size includes the 1-cell border on each side; cap the width so
  -- the float stays compact inside wide windows.
  config.options.win.width = { min = 20, max = math.min(width, 60) }
  config.options.win.height = { min = 1, max = math.max(1, height - 2) }

  render(...)

  local win = view.view and view.view.win
  if not (win and vim.api.nvim_win_is_valid(win)) then
    return
  end

  local float_height = vim.api.nvim_win_get_height(win)
  local float_width = vim.api.nvim_win_get_width(win)
  local pane_bottom = pos[1] + height - 1
  -- row/col position the outer top-left including the 1-cell rounded border;
  -- align the bottom-left of the bordered float with the active pane.
  local row = math.max(pos[1], math.min(pane_bottom - float_height - 1, vim.o.lines - float_height - 2))
  local col = math.max(0, math.min(pos[2], vim.o.columns - float_width - 2))
  vim.api.nvim_win_set_config(win, { relative = "editor", row = row, col = col })
  -- The help footer is a separate float relative to the view; refresh it so it
  -- follows the moved popup.
  if view.footer and view.footer.win and vim.api.nvim_win_is_valid(view.footer.win) then
    view.footer:show()
  end
  -- nvim_win_set_config does not repaint this float until the next event.
  vim.cmd.redraw()
end
