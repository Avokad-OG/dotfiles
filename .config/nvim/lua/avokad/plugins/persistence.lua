-- persistence.nvim: auto-saves the session for the current directory (and git
-- branch) on exit; restored manually via <leader>qs/qS/ql or the dashboard's
-- Restore Session key. Defaults: state-dir sessions, need >= 1 named file.
require("persistence").setup({})

-- Snacks explorer/picker layouts use non-file windows. Close them before
-- persistence writes the session; otherwise mksession saves the explorer's
-- split and restores it as an empty buffer.
vim.api.nvim_create_autocmd("User", {
  pattern = "PersistenceSavePre",
  callback = function()
    for _, picker in ipairs(require("snacks").picker.get()) do
      if picker.layout then
        picker.layout:close()
      end
    end
  end,
})
