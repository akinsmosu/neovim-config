local function normalize_vstest_positions(adapter)
  local discover_positions = adapter.discover_positions

  adapter.discover_positions = function(path)
    local tree = discover_positions(path)
    if tree then
      for _, node in tree:iter_nodes() do
        local position = node:data()
        if position.type == "parameterized" then
          -- neotest-vstest uses this custom type for a group of test cases,
          -- but neotest's status consumer only supports standard types.
          position.type = "namespace"
        end
      end
    end
    return tree
  end

  return adapter
end

return {
  -- Roslyn LSP plugin (replaces OmniSharp entirely)
  {
    "seblyng/roslyn.nvim",
    ft = { "cs", "razor" },
    opts = {
      filewatching = "auto",
    },
    config = function(_, opts)
      require("roslyn").setup(opts)

      -- Auto-generate XML doc comment skeletons on '///', mirroring
      -- VS/Rider behavior. Uses Roslyn's _vs_onAutoInsert request, which
      -- fills in <summary> plus a <param> for each parameter already
      -- present in the method signature.
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          local bufnr = args.buf
          if not (client and (client.name == "roslyn" or client.name == "roslyn_ls")) then
            return
          end

          vim.api.nvim_create_autocmd("InsertCharPre", {
            desc = "Roslyn: auto-insert XML doc comment on '/'.",
            buffer = bufnr,
            callback = function()
              local char = vim.v.char
              if char ~= "/" then
                return
              end

              local row, col = unpack(vim.api.nvim_win_get_cursor(0))
              row, col = row - 1, col + 1
              local uri = vim.uri_from_bufnr(bufnr)

              local params = {
                _vs_textDocument = { uri = uri },
                _vs_position = { line = row, character = col },
                _vs_ch = char,
                _vs_options = {
                  tabSize = vim.bo[bufnr].tabstop,
                  insertSpaces = vim.bo[bufnr].expandtab,
                },
              }

              -- Defer so the request fires after the buffer reflects the
              -- just-typed '/'.
              vim.defer_fn(function()
                client:request("textDocument/_vs_onAutoInsert", params, function(err, result, _)
                  if err or not result then
                    return
                  end

                  -- Roslyn returns newText with its own absolute indentation
                  -- already applied to every line. vim.snippet.expand()
                  -- *also* re-applies the current line's indent to each
                  -- snippet line, which stacks on top and produces double
                  -- indentation. Strip the leading whitespace from every
                  -- line but the first so only the snippet engine's
                  -- indentation applies.
                  local new_text = result._vs_textEdit.newText
                  local lines = vim.split(new_text, "\n", { plain = true })
                  for i = 2, #lines do
                    lines[i] = lines[i]:gsub("^%s+", "")
                  end
                  new_text = table.concat(lines, "\n")

                  vim.snippet.expand(new_text)
                end, bufnr)
              end, 1)
            end,
          })
        end,
      })
    end,
  },

  -- Explicitly disable OmniSharp so it doesn't conflict with roslyn.nvim
  -- (important if lazyvim.plugins.extras.lang.dotnet is ever enabled)
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        omnisharp = { enabled = false },
        roslyn_ls = { enabled = false },
      },
    },
  },

  -- Treesitter grammar for C#
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      if type(opts.ensure_installed) == "table" then
        vim.list_extend(opts.ensure_installed, { "c_sharp" })
      end
    end,
  },

  -- Mason: ensure tools are installed
  {
    "mason-org/mason.nvim",
    opts = {
      registries = {
        "github:mason-org/mason-registry",
      },
      ensure_installed = { "netcoredbg", "roslyn-language-server" },
    },
  },

  -- Debugger config for .NET (netcoredbg)
  {
    "mfussenegger/nvim-dap",
    optional = true,
    opts = function()
      local dap = require("dap")
      local dotnet = require("config.nvim-dap-dotnet")
      local repl = require("dap.repl")

      dap.set_log_level("TRACE")

      local function netcoredbg_command()
        return vim.g.netcoredbg_path or vim.env.NETCOREDBG_PATH or vim.fn.exepath("netcoredbg")
      end

      local function netcoredbg_arch_error(command)
        if vim.fn.executable(command) == 0 then
          return "netcoredbg executable not found: " .. command
        end

        local buildinfo = vim.fn.system({ command, "--buildinfo" })
        local target_arch = buildinfo:match("Target arch:%s+([%w_%-]+)")
        if vim.uv.os_uname().machine == "arm64" and target_arch == "x64" then
          return "netcoredbg is x64 but this Mac and dotnet runtime are arm64. "
            .. "Install an arm64 netcoredbg and set vim.g.netcoredbg_path or NETCOREDBG_PATH. Current path: "
            .. command
        end

        return nil
      end

      local netcoredbg_adapter = {
        type = "executable",
        command = netcoredbg_command(),
        args = { "--interpreter=vscode" },
        options = { detached = false },
      }

      local function append_repl(message)
        repl.append("[netcoredbg] " .. message, "$", { newline = true })
      end

      netcoredbg_adapter.enrich_config = function(config, on_config)
        local architecture_error = netcoredbg_arch_error(netcoredbg_adapter.command)
        if architecture_error then
          append_repl(architecture_error)
          vim.notify(architecture_error, vim.log.levels.ERROR, { title = "nvim-dap" })
          return
        end

        append_repl("resolved launch config: " .. vim.inspect({
          type = config.type,
          name = config.name,
          request = config.request,
          program = config.program,
          cwd = config.cwd,
          args = config.args,
          console = config.console,
          stopAtEntry = config.stopAtEntry,
          env = config.env,
        }))
        on_config(config)
      end

      dap.adapters["coreclr"] = netcoredbg_adapter
      dap.adapters["netcoredbg"] = netcoredbg_adapter

      dap.defaults.coreclr.on_output = function(_, body)
        if body.category == "telemetry" then
          return
        end

        repl.append(body.output or "", "$", { newline = false })
      end
      dap.defaults.netcoredbg.on_output = dap.defaults.coreclr.on_output

      local launch_config = {
        type = "coreclr",
        name = "Launch .NET project",
        request = "launch",
        program = function()
          return dotnet.build_dll_path()
        end,
        cwd = function()
          return dotnet.find_project_root() or vim.fn.getcwd()
        end,
        env = function()
          return dotnet.build_env()
        end,
        args = {},
        console = "internalConsole",
        stopAtEntry = false,
      }

      for _, lang in ipairs({ "cs", "fsharp", "vb" }) do
        dap.configurations[lang] = { launch_config }
      end

      dap.listeners.after.initialize["netcoredbg_config"] = function(_, err)
        if err then
          local message = err.message or tostring(err)
          append_repl("initialize failed: " .. message)
          vim.notify("netcoredbg initialize failed: " .. message, vim.log.levels.ERROR, { title = "nvim-dap" })
        else
          append_repl("initialize request accepted")
        end
      end

      dap.listeners.after.launch["netcoredbg_config"] = function(_, err)
        if err then
          local message = err.message or tostring(err)
          append_repl("launch failed: " .. message)
          vim.notify("netcoredbg launch failed: " .. message, vim.log.levels.ERROR, { title = "nvim-dap" })
        else
          append_repl("launch request accepted")
        end
      end

      dap.listeners.after.event_initialized["netcoredbg_config"] = function()
        append_repl("session initialized")
      end

      dap.listeners.after.event_exited["netcoredbg_config"] = function(_, body)
        local exit_code = body and body.exitCode
        append_repl("process exited" .. (exit_code and (" with code " .. exit_code) or ""))
      end

      dap.listeners.after.event_terminated["netcoredbg_config"] = function()
        append_repl("session terminated")
      end
    end,
  },
  {
    "jay-babu/mason-nvim-dap.nvim",
    optional = true,
    opts = {
      handlers = {
        coreclr = function(config)
          config.adapters = require("dap").adapters.coreclr or config.adapters
          config.configurations = {}
          require("mason-nvim-dap").default_setup(config)
        end,
      },
    },
  },

  -- neotest-vstest: adapter for running .NET tests via neotest
  -- Requires lazyvim.plugins.extras.test.core to be enabled via :LazyExtras
  { "Nsidorenco/neotest-vstest" },
  {
    "nvim-neotest/neotest",
    optional = true,
    opts = function(_, opts)
      opts.adapters = opts.adapters or {}
      opts.adapters["neotest-vstest"] = false
      table.insert(
        opts.adapters,
        normalize_vstest_positions(require("neotest-vstest")({ timeout_ms = 60 * 1000 }))
      )
    end,
  },
}
