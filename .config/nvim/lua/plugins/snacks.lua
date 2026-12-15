-- Snacks' select picker is centered with a fixed-height layout, and its prompt
-- sits one row inside the top border. Keep `vim.ui.input` on that same row so
-- the callout type picker and header input do not jump vertically.
local select_height = 0.4

return {
  "folke/snacks.nvim",
  opts = {
    scroll = {
      enabled = false, -- Disable scrolling animations
    },
    -- Snacks hides dotfiles unless a source opts in: `files` runs fd without
    -- `--hidden` and `grep` passes rg `--no-hidden`. `.gitignore` still
    -- applies, and both sources exclude `.git` themselves.
    picker = {
      sources = {
        files = { hidden = true },
        grep = { hidden = true },
      },
      layouts = {
        select = {
          layout = { height = select_height },
        },
      },
    },
    input = {
      win = {
        row = function()
          local picker_height = math.floor(vim.o.lines * select_height)
          return math.floor((vim.o.lines - picker_height) / 2) + 1
        end,
      },
    },
  },
}
