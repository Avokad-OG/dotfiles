-- mini.surround: add/delete/find/replace surrounding pairs.
-- gs* prefix is required because flash.nvim owns the `s` prefix.
require("mini.surround").setup({
  mappings = {
    add = "gsa", -- add a surrounding
    delete = "gsd", -- delete a surrounding
    find = "gsf", -- jump to next surrounding
    find_left = "gsF", -- jump to previous surrounding
    highlight = "gsh", -- highlight a surrounding
    replace = "gsr", -- replace a surrounding
    suffix_last = "l", -- suffix for previous surrounding (e.g. gsdl)
    suffix_next = "n", -- suffix for next surrounding (e.g. gsdn)
  },
})
