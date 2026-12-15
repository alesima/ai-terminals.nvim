-- Minimal init for the docs/demo.gif recording (no plugin manager needed).
vim.g.mapleader = " "
vim.opt.number = true
vim.opt.termguicolors = true
vim.opt.runtimepath:append("/Users/alex/.local/share/nvim/lazy/snacks.nvim")
vim.opt.runtimepath:prepend("/Users/alex/Projects/personal/ai-terminals.nvim")
require("ai-terminals").setup({})
