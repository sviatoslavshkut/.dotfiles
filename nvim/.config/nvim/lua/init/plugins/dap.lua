return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "theHamsta/nvim-dap-virtual-text",
      "nvim-neotest/nvim-nio",
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")
      local dap_virtual_text = require("nvim-dap-virtual-text")
      local keymap = vim.keymap
      local uv = vim.uv

      dapui.setup()
      dap_virtual_text.setup()

      -- Directories scanned for the debuggee, in order; cwd is the last resort.
      local build_dirs = { "build", "cmake-build-debug", "cmake-build-release", "out", "bin", "target" }

      -- Extensions that carry the executable bit but are never a debuggee.
      local not_a_debuggee = {
        a = true,
        bash = true,
        cmake = true,
        js = true,
        json = true,
        lua = true,
        ninja = true,
        o = true,
        pl = true,
        py = true,
        rb = true,
        sh = true,
        so = true,
        txt = true,
        zsh = true,
      }

      ---@param root string
      ---@return string[] paths sorted by mtime, newest first
      local function list_executables(root)
        local exec_bits = tonumber("111", 8)
        local found = {}
        local ok, iter = pcall(vim.fs.dir, root, { depth = 10 })
        if not ok then
          return {}
        end
        for name, type in iter do
          local ext = name:match("%.([%w_]+)$")
          local relpath = "/" .. name
          local ignored = relpath:find("/%.git/")
            or relpath:find("/CMakeFiles/")
            or relpath:find("/node_modules/")
            or relpath:find("/%.cache/")
          if type == "file" and not ignored and not (ext and not_a_debuggee[ext]) then
            local path = vim.fs.joinpath(root, name)
            local stat = uv.fs_stat(path)
            if stat and bit.band(stat.mode, exec_bits) ~= 0 then
              table.insert(found, { path = path, mtime = stat.mtime.sec })
            end
          end
        end
        table.sort(found, function(a, b)
          return a.mtime > b.mtime
        end)
        return vim.tbl_map(function(entry)
          return entry.path
        end, found)
      end

      local last_program = {}
      local last_args = {}

      --- Pick the debuggee: newest build first, last used pinned to the top.
      local function pick_program()
        local cwd = vim.fn.getcwd()
        local candidates = {}
        for _, dir in ipairs(build_dirs) do
          local path = vim.fs.joinpath(cwd, dir)
          if uv.fs_stat(path) then
            candidates = list_executables(path)
            if next(candidates) then
              break
            end
          end
        end
        if not next(candidates) then
          candidates = list_executables(cwd)
        end

        local last = last_program[cwd]
        if last and uv.fs_stat(last) then
          candidates = vim.tbl_filter(function(path)
            return path ~= last
          end, candidates)
          table.insert(candidates, 1, last)
        end
        if not next(candidates) then
          vim.notify("No executable found under " .. cwd, vim.log.levels.WARN, { title = "DAP" })
          return dap.ABORT
        end

        local choice = require("dap.ui").pick_one(candidates, "Select executable: ", function(path)
          local label = vim.fn.fnamemodify(path, ":.")
          return path == last and ("(last) " .. label) or label
        end)
        if not choice then
          return dap.ABORT
        end
        last_program[cwd] = choice
        return choice
      end

      --- Prompt for argv, pre-filled with what this project was last given.
      local function ask_args()
        local cwd = vim.fn.getcwd()
        local input = vim.fn.input({ prompt = "Args: ", default = last_args[cwd] or "" })
        last_args[cwd] = input
        return require("dap.utils").splitstr(input)
      end

      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapLogPoint", { text = "▶", texthl = "DiagnosticInfo" })
      vim.fn.sign_define("DapStopped", { text = "→", texthl = "DiagnosticWarn", linehl = "Visual" })

      keymap.set("n", "<leader>b", dap.toggle_breakpoint, { desc = "Toggle breakpoint" })
      keymap.set("n", "<leader>db", dap.toggle_breakpoint, { desc = "Debug: toggle breakpoint" })
      keymap.set("n", "<leader>dB", function()
        vim.ui.input({ prompt = "Breakpoint condition: " }, function(condition)
          if condition and condition ~= "" then
            dap.set_breakpoint(condition)
          end
        end)
      end, { desc = "Debug: conditional breakpoint" })
      keymap.set("n", "<leader>dp", function()
        vim.ui.input({ prompt = "Log point message: " }, function(message)
          if message and message ~= "" then
            dap.set_breakpoint(nil, nil, message)
          end
        end)
      end, { desc = "Debug: log point" })
      keymap.set("n", "<leader>dL", function()
        dap.list_breakpoints(true)
      end, { desc = "Debug: list breakpoints (quickfix)" })
      keymap.set("n", "<leader>dC", dap.clear_breakpoints, { desc = "Debug: clear all breakpoints" })

      keymap.set("n", "<leader>dc", dap.run_to_cursor, { desc = "Debug: run to cursor" })
      keymap.set("n", "<leader>dr", dap.run_last, { desc = "Debug: re-run last session" })
      keymap.set("n", "<leader>du", dapui.toggle, { desc = "Debug: toggle UI" })
      keymap.set({ "n", "v" }, "<leader>de", function()
        dapui.eval(nil, { enter = true })
      end, { desc = "Debug: evaluate under cursor" })

      keymap.set("n", "<F9>", dap.continue, { desc = "Debug: start/continue" })
      keymap.set("n", "<F7>", dap.step_into, { desc = "Debug: step into" })
      keymap.set("n", "<F8>", dap.step_over, { desc = "Debug: step over" })
      keymap.set("n", "<F6>", dap.step_out, { desc = "Debug: step out" })
      keymap.set("n", "<F12>", dap.restart, { desc = "Debug: restart" })
      keymap.set("n", "<F11>", dap.terminate, { desc = "Debug: stop" })

      dap.adapters.gdb = {
        type = "executable",
        command = "gdb",
        args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
      }

      dap.configurations.cpp = {
        {
          name = "Launch",
          type = "gdb",
          request = "launch",
          program = pick_program,
          cwd = "${workspaceFolder}",
          stopAtBeginningOfMainSubprogram = false,
        },
        {
          name = "Launch (with arguments)",
          type = "gdb",
          request = "launch",
          program = pick_program,
          args = ask_args,
          cwd = "${workspaceFolder}",
          stopAtBeginningOfMainSubprogram = false,
        },
        {
          name = "Attach to process",
          type = "gdb",
          request = "attach",
          pid = function()
            return require("dap.utils").pick_process()
          end,
          cwd = "${workspaceFolder}",
        },
      }

      dap.configurations.c = dap.configurations.cpp

      dap.listeners.before.attach.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.launch.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated.dapui_config = function()
        dapui.close()
      end
      dap.listeners.before.event_exited.dapui_config = function()
        dapui.close()
      end
    end,
  },
}
