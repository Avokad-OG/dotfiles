-- Insert Markdown callouts (Obsidian/GitHub alert syntax) with a native
-- vim.ui.select picker, so any select provider (including snacks.nvim) works.

-- Markdown callout types supported by Obsidian/GitHub alert syntax.
local CALLOUTS = { "NOTE", "TIP", "IMPORTANT", "WARNING", "CAUTION", "ERROR" }

local M = {}

-- True when the buffer's filetype is Markdown (markdown, markdown_inline, ...).
local function is_markdown_buffer(buf)
  return vim.bo[buf].filetype:match("^markdown") ~= nil
end

-- Like is_markdown_buffer, but warns the user and returns false outside Markdown.
local function require_markdown(buf)
  if is_markdown_buffer(buf) then
    return true
  end
  vim.notify("Markdown callouts are only available in Markdown buffers", vim.log.levels.WARN)
  return false
end

-- Ask for callout kind, then optional header title, then call callback(kind, title).
local function pick_callout(callback)
  vim.ui.select(CALLOUTS, {
    prompt = "Callout type:",
    format_item = function(item)
      return "[!" .. item .. "]"
    end,
  }, function(kind)
    if not kind then
      return
    end
    vim.ui.input({ prompt = "Callout header: " }, function(header)
      if header == nil then
        return
      end
      callback(kind, vim.trim(header))
    end)
  end)
end

-- Format the `> [!KIND] title` header line.
local function header_line(kind, title)
  local line = "> [!" .. kind .. "]"
  if title ~= "" then
    line = line .. " " .. title
  end
  return line
end

-- Prefix one content line with `> `; blank lines become a bare `>`.
local function quoted(line)
  if line == "" then
    return ">"
  end
  return "> " .. line
end

-- Build a complete quoted callout block from a kind, title and body lines.
local function build_callout(kind, title, lines)
  local out = { header_line(kind, title), ">" }
  for _, line in ipairs(lines) do
    out[#out + 1] = quoted(line)
  end
  return out
end

-- Return the window showing buf (current window or another split).
local function target_window(buf)
  local win = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_buf(win) == buf then
    return win
  end
  local other = vim.fn.bufwinid(buf)
  return other ~= -1 and other or nil
end

--- Wrap 1-based inclusive line range in a callout, preserving line breaks.
function M.wrap_range(line1, line2)
  local buf = vim.api.nvim_get_current_buf()
  if not require_markdown(buf) then
    return
  end
  local start_line = math.min(line1, line2)
  local end_line = math.max(line1, line2)
  if start_line < 1 then
    return
  end
  local selected = vim.api.nvim_buf_get_lines(buf, start_line - 1, end_line, false)
  if #selected == 0 then
    return
  end

  pick_callout(function(kind, title)
    if not vim.api.nvim_buf_is_valid(buf) or not is_markdown_buffer(buf) then
      return
    end
    local callout = build_callout(kind, title, selected)
    vim.api.nvim_buf_set_lines(buf, start_line - 1, end_line, false, callout)
    local win = target_window(buf)
    if win then
      local last_line = start_line + #callout - 1
      local last_text = callout[#callout]
      vim.api.nvim_win_set_cursor(win, { last_line, math.max(#last_text - 1, 0) })
    end
  end)
end

--- Wrap the last visual selection, expanding it to full lines.
function M.wrap_selection()
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", true)
  local line1 = vim.fn.line("'<")
  local line2 = vim.fn.line("'>")
  if line1 < 1 or line2 < 1 then
    return
  end
  M.wrap_range(line1, line2)
end

--- Insert an empty callout below the cursor line and enter insert mode at the
--- end of its content line, leaving two blank lines after the callout.
function M.insert()
  local buf = vim.api.nvim_get_current_buf()
  if not require_markdown(buf) then
    return
  end
  local line = vim.api.nvim_win_get_cursor(0)[1]

  pick_callout(function(kind, title)
    if not vim.api.nvim_buf_is_valid(buf) or not is_markdown_buffer(buf) then
      return
    end
    local inserted = { header_line(kind, title), ">", "> ", "", "" }
    vim.api.nvim_buf_set_lines(buf, line, line, false, inserted)
    local win = target_window(buf)
    if win then
      vim.api.nvim_win_set_cursor(win, { line + 3, 1 })
    end
    vim.cmd("startinsert!")
  end)
end

-- Register the :MarkdownCallout [range] Ex command.
function M.setup()
  vim.api.nvim_create_user_command("MarkdownCallout", function(opts)
    if opts.range and opts.range > 0 then
      M.wrap_range(opts.line1, opts.line2)
    else
      M.insert()
    end
  end, {
    range = true,
    desc = "Insert a Markdown callout",
  })
end

return M
