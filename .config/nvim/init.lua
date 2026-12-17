-- Entry point: load core editor settings first, then declare/setup plugins.

-- Compile Lua modules to bytecode cache for faster startups.
vim.loader.enable()

-- Core Neovim configuration: options, keymaps, autocmds and Ex commands.
require("avokad.config.options")
require("avokad.config.keymaps")
require("avokad.config.autocmds")
require("avokad.config.commands")

-- Plugin declarations, per-plugin setup and colorscheme restoration.
require("avokad.plugins.init")
