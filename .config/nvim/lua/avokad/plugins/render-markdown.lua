-- render-markdown.nvim: renders Markdown in-buffer (headings, tables, callouts,
-- code blocks, checkboxes). Toggled with <leader>um (config/keymaps.lua) or
-- :RenderMarkdown toggle.
require("render-markdown").setup({
  -- LaTeX rendering is off (avoids extra parser/utftex dependencies).
  latex = { enabled = false },
})
