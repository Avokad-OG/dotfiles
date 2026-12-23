-- Core Neovim options. Plugin behavior belongs in lua/avokad/plugins/.

-- Leader key (Space); must be set before plugins define leader mappings.
vim.g.mapleader = " "

-- Keep Neovim's own registers for y/p; the OS clipboard is opt-in through the
-- <leader>y / <leader>p maps, so edits never prompt or wait on an OSC 52 read.
vim.o.clipboard = ""

-- Headless/SSH sessions have no local clipboard; copies go out as OSC 52.
require("avokad.utils.remote_clipboard").setup()

-- Show absolute line number plus relative distance to the cursor line.
vim.o.number = true
vim.o.relativenumber = true

-- Wrap long lines at word boundaries and keep wrapped lines indented.
vim.o.wrap = true
vim.o.linebreak = true
vim.o.breakindent = true

-- Indentation: two spaces, tabs expanded to spaces.
vim.o.expandtab = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.softtabstop = 0

-- Enable mouse support in all modes.
vim.o.mouse = "a"

-- Do not leave swap or backup files next to edited files.
vim.o.swapfile = false
vim.o.writebackup = false

-- Floating windows: rounded borders; show window title.
vim.o.winborder = "rounded"
vim.o.title = true

-- Briefly highlight the matching bracket when typing one (200 ms).
vim.o.showmatch = true
vim.o.matchtime = 2

-- Resolve terminal keycodes immediately instead of waiting for more input.
vim.o.ttimeoutlen = 0

-- Keep 10 lines visible above/below the cursor.
vim.o.scrolloff = 10

-- Skip bulky build/vendor paths in file finding and completion.
vim.o.wildignore = "*/node_modules/*,*.o,*.obj,*.pyc,*.class,*.jar"
-- Allow :find to search subdirectories recursively.
vim.opt.path:append("**")
-- Treat '-' as part of a word (useful for CSS/HTML/identifiers).
vim.opt.iskeyword:append("-")

-- Persistent undo: history is stored under stdpath("state")/undo.
vim.o.undofile = true

-- Hide the command-line row; use a single global statusline.
vim.o.cmdheight = 0
vim.o.laststatus = 3

-- Completion popup: 10 visible rows, slightly blended background.
vim.o.pumheight = 10
vim.o.pumblend = 10

-- Case-insensitive search unless the pattern contains uppercase.
vim.o.ignorecase = true
vim.o.smartcase = true

-- Open new horizontal splits below and vertical splits to the right.
vim.o.splitbelow = true
vim.o.splitright = true

-- Always reserve the sign column so diagnostics/git signs do not shift text.
vim.o.signcolumn = "yes"

-- Optional .NET helper: add ~/.dotnet to PATH only when a local SDK exists.
local dotnet_root = vim.fn.expand("~/.dotnet")
if vim.fn.executable(dotnet_root .. "/dotnet") == 1 then
  vim.env.DOTNET_ROOT = dotnet_root
  vim.env.PATH = dotnet_root .. ":" .. vim.env.PATH
end
