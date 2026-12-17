-- Colorscheme plugins configured together in one file (themes are the
-- exception to the one-file-per-plugin rule). All flavors are selectable via
-- <leader>uC; the picked theme is persisted by avokad.utils.theme.

-- Catppuccin: latte, frappe, macchiato and mocha flavors.
require("catppuccin").setup({})

-- Tokyo Night: day, moon, night and storm flavors.
require("tokyonight").setup({})

-- Solarized Osaka: default, light and vivid flavors.
require("solarized-osaka").setup({})
