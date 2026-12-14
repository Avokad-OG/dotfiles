return {
  "folke/snacks.nvim",
  opts = {
    -- Snacks hides dotfiles unless a source opts in: `files` runs fd without
    -- `--hidden` and `grep` passes rg `--no-hidden`. `.gitignore` still
    -- applies, and both sources exclude `.git` themselves.
    picker = {
      sources = {
        files = { hidden = true },
        grep = { hidden = true },
      },
    },
  },
}
