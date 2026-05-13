-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")
-- Alternates between gruvbox-material and catppuccin on <leader>ut
local themes = { "gruvbox-material", "catppuccin" }

local function toggle_theme()
  local current = vim.g.colors_name or ""
  -- normalize catppuccin variants (catppuccin-mocha, etc.) to base name
  local base = current:match("^catppuccin") and "catppuccin" or current

  local next_theme = themes[1]
  for i, t in ipairs(themes) do
    if t == base then
      next_theme = themes[(i % #themes) + 1]
      break
    end
  end

  vim.cmd.colorscheme(next_theme)
  vim.notify("Colorscheme: " .. next_theme, vim.log.levels.INFO)
end

vim.keymap.set("n", "<leader>ut", toggle_theme, { desc = "Toggle colorscheme" })

-- Set your default on startup
vim.cmd.colorscheme("catppuccin")
