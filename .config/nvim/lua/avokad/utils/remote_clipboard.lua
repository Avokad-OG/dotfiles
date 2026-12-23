-- Copy through the terminal's OS clipboard as OSC 52 when there is no local
-- clipboard to talk to: headless Linux (a VM over SSH or a Rex remote session)
-- or any SSH session. Display sessions keep wl-copy/xclip/pbcopy, and $TMUX
-- keeps Neovim's own tmux provider.
local M = {}

function M.setup()
  local ssh = vim.env.SSH_CONNECTION ~= nil or vim.env.SSH_TTY ~= nil
  -- No display server means nothing local can own the clipboard. SSH_TTY is
  -- not set inside a Rex remote session, so this cannot depend on SSH alone.
  local headless = vim.fn.has("mac") == 0 and vim.env.DISPLAY == nil and vim.env.WAYLAND_DISPLAY == nil
  local tmux = vim.env.TMUX ~= nil and vim.fn.executable("tmux") == 1
  if tmux or not (ssh or headless) then
    return
  end

  vim.g.clipboard = "osc52"
end

return M
