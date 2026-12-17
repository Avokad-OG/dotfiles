# Neovim config rules

- Modify only `~/dotfiles/.config/nvim`; never touch other `.config/` dirs or
  installers until told.
- Work on branch `nvim-rewrite` (from `main`); edit live and reload with
  `:restart`.
- Target Neovim 0.13+ built-ins: `vim.pack`, `vim.lsp.enable`, `ui2`,
  `after/lsp/<server>.lua`, `:restart`.
- Lua namespace: all code under `lua/avokad/` — `config/` for config, `plugins/`
  for plugin configs, `utils/` for custom features.
- `init.lua` load order: `vim.loader` →
  `avokad.config.{options,keymaps,autocmds,commands}` → `avokad.plugins.init`.
- Plugins: one `vim.pack.add()` in `lua/avokad/plugins/init.lua`; one config
  file per plugin at `lua/avokad/plugins/<name>.lua` (no dots in filenames).
  Exception: all colorscheme plugins are configured together in
  `lua/avokad/plugins/themes.lua`.
- Every Lua file must start with a comment stating its purpose; add section
  and inline comments for non-obvious logic so intent is clear at first glance.
- Plugin configs stay minimal (load without errors) and use plugin defaults;
  customize only when asked.
- For new features check snacks.nvim first, then standalone mini.nvim modules;
  never install the full mini suite.
- Do not port old plugin keymaps; use plugin defaults. Record all plugin
  keymaps, relied-on Neovim built-in keymaps, and actions lacking keymaps
  (blank) in `keymaps.md`.
- Update `keymaps.md` whenever a plugin is installed.
- Tell the user before adding technical complexity in any file in
  `~/dotfiles/.config/nvim/`.
- Implementation steps (config setup, custom feature, plugin install) must be
  small, dependency-ordered and testable. Verify each step via startup errors,
  `:messages`, `:checkhealth`, and keymap checks; headless exit code 0 alone is
  not proof.
- `nvim-pack-lock.json` and `lazy-lock.json` stay gitignored.
- OS installers stay untouched until told.
- Do not commit changes until the user confirms the unstaged code changes are
  OK to go. Leave changes unstaged in the working tree for review; it is easier
  for the user to inspect unstaged files than a commit.
- After a change, report what changed, which files, and what to test on the
  user's side. Wait for confirmation before starting the next step; commit only
  after the user approves the changes.
