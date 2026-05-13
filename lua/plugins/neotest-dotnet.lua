return {
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-neotest/nvim-nio",  -- add this
      "nvim-lua/plenary.nvim",  -- add this too if not already present
      "nvim-treesitter/nvim-treesitter",
      "Issafalcon/neotest-dotnet",
      "Issafalcon/neotest-dotnet",
    },
    opts = function(_, opts)
      opts.adapters = opts.adapters or {}
      table.insert(opts.adapters, require("neotest-dotnet")({
        dap = {
          args = { justMyCode = false },
          adapter_name = "netcoredbg",
        },
        -- Add custom test attributes if needed, e.g.:
        custom_attributes = {
           xunit = { "MyCustomFactAttribute" },
        --   nunit = { "MyCustomTestAttribute" },
        --   mstest = { "MyCustomTestMethodAttribute" },
        },
        dotnet_additional_args = {
          "--verbosity normal",
        },
        discovery_root = "project", -- or "solution" if you have a .sln file
      }))
    end,
  },
}
