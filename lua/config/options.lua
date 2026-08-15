-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Stop LazyVim/conform from formatting every buffer on save.
-- Manual formatting is still available with LazyVim's normal format command/keymap.
vim.g.autoformat = false

-- Only use Prettier when the project has a Prettier config it can discover.
vim.g.lazyvim_prettier_needs_config = true
vim.opt.termguicolors = true

vim.env.PATH = vim.env.PATH .. ":/opt/homebrew/bin"
