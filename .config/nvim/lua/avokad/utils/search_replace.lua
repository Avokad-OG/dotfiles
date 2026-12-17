local M = {}

local function get_visual_selection()
  local mode = vim.fn.visualmode()
  if not mode or mode == "" then
    return ""
  end
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")
  if mode == "V" then
    return table.concat(vim.fn.getline(start_pos[2], end_pos[2]), "\n")
  end
  local lines = vim.fn.getregion(start_pos, end_pos, { type = mode })
  return table.concat(lines, "\n")
end

local function search_replace(confirm, default_search)
  local opts = { prompt = "Search for: " }
  if default_search and default_search ~= "" then
    opts.default = default_search
  end
  vim.ui.input(opts, function(search)
    if not search or search == "" then
      return
    end
    vim.ui.input({ prompt = "Replace with: " }, function(replacement)
      if replacement == nil then
        return
      end
      -- Treat input literally: escape Vim regex metacharacters.
      local pattern = vim.fn.escape(search, [[\/.*[]^$~]]):gsub("\n", "\\n")
      local rep = vim.fn.escape(replacement, [[\/&~]])
      local flags = confirm and "gc" or "g"
      vim.cmd(("%%s/%s/%s/%s"):format(pattern, rep, flags))
    end)
  end)
end

local function search_replace_visual(confirm)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", true)
  search_replace(confirm, get_visual_selection())
end

function M.normal(confirm)
  search_replace(confirm)
end

function M.visual(confirm)
  search_replace_visual(confirm)
end

return M
