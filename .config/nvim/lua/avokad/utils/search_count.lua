-- Search count badge: show the current search match count (e.g. [2/3]) in a
-- small floating window next to the focused match. Noice's search-count view
-- is disabled so this is the only search-count UI.

local M = {}

local ns = vim.api.nvim_create_namespace("avokad.search_count")
local state = { win = nil, buf = nil, winid = nil, cursor = nil }

-- Close the badge and release its window/buffer.
local function close()
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    pcall(vim.api.nvim_win_close, state.win, true)
  end
  if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
    pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
  end
  state.win, state.buf, state.winid, state.cursor = nil, nil, nil, nil
end

-- Width in display cells of the match starting at the cursor column.
local function match_width()
  local pos = vim.api.nvim_win_get_cursor(0)
  local line = vim.api.nvim_get_current_line()
  local pattern = vim.fn.getreg("/")
  if pattern == "" then
    return 0
  end
  local match = vim.fn.matchstrpos(line, pattern, pos[2])
  if type(match) == "table" and type(match[3]) == "number" and match[3] > pos[2] then
    return vim.fn.strdisplaywidth(vim.fn.strpart(line, pos[2], match[3] - pos[2]))
  end
  return 0
end

-- Open a 1-row badge right after the focused match, anchored to the cursor.
local function show(count)
  close()
  local pos = vim.api.nvim_win_get_cursor(0)
  local text = " " .. count .. " "
  local width = vim.api.nvim_strwidth(text)
  local offset = match_width() + 1
  -- Keep the badge on screen when the match is near the right edge.
  local spos = vim.fn.screenpos(0, pos[1], pos[2] + 1)
  if type(spos) == "table" and spos.col and spos.col > 0 and spos.col + offset + width > vim.o.columns then
    offset = -width - 1
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, {
    relative = "cursor",
    row = 0,
    col = offset,
    width = width,
    height = 1,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 250,
    noautocmd = true,
  })
  if not ok then
    vim.api.nvim_buf_delete(buf, { force = true })
    return
  end
  vim.api.nvim_set_option_value("winhighlight", "NormalFloat:AvokadSearchCount", { win = win })
  state.win, state.buf, state.winid = win, buf, vim.api.nvim_get_current_win()
  state.cursor = { pos[1], pos[2] }
end

-- Extract the trailing "[current/total]" count from a search_count message.
local function parse_count(content)
  if type(content) ~= "table" then
    return nil
  end
  local text = {}
  for _, chunk in ipairs(content) do
    if type(chunk) == "table" and type(chunk[2]) == "string" then
      text[#text + 1] = chunk[2]
    end
  end
  local message = table.concat(text)
  return vim.trim(message:match("(%[[^%]]+%])%s*$") or "")
end

-- Hide when the cursor leaves the focused match or highlights are cleared.
local function on_cursor_moved()
  if not state.win then
    return
  end
  if vim.v.hlsearch == 0 then
    close()
    return
  end
  local pos = vim.api.nvim_win_get_cursor(0)
  if
    vim.api.nvim_get_current_win() ~= state.winid
    or not state.cursor
    or pos[1] ~= state.cursor[1]
    or pos[2] ~= state.cursor[2]
  then
    close()
  end
end

-- Public hide hook for call sites that clear search highlights directly.
M.hide = close

-- Attach to Neovim message events and track cursor/context changes.
function M.setup()
  vim.api.nvim_set_hl(0, "AvokadSearchCount", { link = "DiagnosticVirtualTextInfo", default = true })
  local group = vim.api.nvim_create_augroup("AvokadSearchCount", { clear = true })
  vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave", "InsertEnter", "CmdlineEnter", "VimResized" }, {
    group = group,
    callback = close,
  })
  vim.api.nvim_create_autocmd("CursorMoved", {
    group = group,
    callback = on_cursor_moved,
  })
  vim.ui_attach(ns, { ext_messages = true }, function(event, kind, content)
    if event == "msg_show" and kind == "search_count" then
      local count = parse_count(content)
      if count and count ~= "" then
        vim.schedule(function()
          show(count)
        end)
      end
    elseif event == "msg_clear" then
      vim.schedule(close)
    end
  end)
end

return M
