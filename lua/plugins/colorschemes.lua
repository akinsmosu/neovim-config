return {
  {
    "sainnhe/gruvbox-material",
    lazy = false,
    priority = 1000,
    config = function()
      vim.g.gruvbox_material_enable_italic = true
      vim.g.gruvbox_material_background = "medium"  -- 'hard', 'medium', 'soft'
      vim.g.gruvbox_material_foreground = "material" -- 'material', 'mix', 'original'
      vim.g.gruvbox_material_better_performance = 1
    end,
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "macchiato", -- latte, frappe, macchiato, mocha
        background = { light = "latte", dark = "mocha" },
        integrations = {
          gitsigns = true,
          nvimtree = true,
          telescope = { enabled = true },
          which_key = true,
          mini = { enabled = true },
        },
      })
    end,
  },
  {
    -- Tie them together with a keybind
    "folke/which-key.nvim", -- optional, just for the description
    optional = true,
  },
}
