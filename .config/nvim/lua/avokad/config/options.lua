vim.g.mapleader = " "

vim.o.clipboard = "unnamedplus"

vim.o.number = true
vim.o.relativenumber = true

vim.o.wrap = true
vim.o.linebreak = true
vim.o.breakindent = true

vim.o.expandtab = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.softtabstop = 0

vim.o.mouse = "a"
vim.o.swapfile = false
vim.o.writebackup = false

vim.o.winborder = "rounded"
vim.o.title = true
vim.o.showmatch = true
vim.o.matchtime = 2
vim.o.ttimeoutlen = 0
vim.o.scrolloff = 10

vim.o.wildignore = "*/node_modules/*,*.o,*.obj,*.pyc,*.class,*.jar"
vim.opt.path:append("**")
vim.opt.iskeyword:append("-")

vim.o.undofile = true

vim.o.cmdheight = 0
vim.o.laststatus = 3
vim.o.pumheight = 10
vim.o.pumblend = 10

vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.signcolumn = "yes"

-- Optional .NET helper: only when a local SDK exists.
local dotnet_root = vim.fn.expand("~/.dotnet")
if vim.fn.executable(dotnet_root .. "/dotnet") == 1 then
  vim.env.DOTNET_ROOT = dotnet_root
  vim.env.PATH = dotnet_root .. ":" .. vim.env.PATH
end
