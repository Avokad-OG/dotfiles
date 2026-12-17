-- blink.cmp: completion menu with LSP, path, snippet and buffer sources.
-- Installed on branch v1 in plugins/init.lua because main is the breaking v2.
require("blink.cmp").setup({
  -- "enter" preset: <CR> accepts, arrows/<C-n>/<C-p> select, <C-space> opens the
  -- menu, <C-e> hides it, <Tab>/<S-Tab> move through snippet placeholders.
  keymap = { preset = "enter" },
  -- Pure-Lua fuzzy matcher: no native binary is downloaded at runtime.
  -- (Default is Rust via a prebuilt download, which only works from a git tag.)
  fuzzy = { implementation = "lua" },
  -- Auto-show the documentation window for the focused item. The snippets
  -- source resolves item.detail to the snippet body, so this previews the
  -- focused snippet (and still shows normal LSP documentation for other items).
  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 500,
    },
  },
  -- Leave completion.list.selection.preselect at its default (true).
})
