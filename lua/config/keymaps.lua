-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
vim.keymap.set("n", "<leader>tf", ":%s/\\r//g<CR>", { desc = "Strip carriage returns" })

-- in your cmp setup (lua/plugins/cmp.lua)
local cmp = require("cmp")

cmp.setup({
  mapping = cmp.mapping.preset.insert({
    ["<C-x><C-o>"] = cmp.mapping.complete(), -- Vim-native fallback
    ["<C-Space>"] = cmp.mapping.complete(),   -- keep this too
    ["<NUL>"]     = cmp.mapping.complete(),
  }),
})
