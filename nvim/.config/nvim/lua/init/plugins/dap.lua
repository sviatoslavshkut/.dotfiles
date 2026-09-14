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

      dapui.setup()
      dap_virtual_text.setup()

      keymap.set("n", "<leader>b", dap.toggle_breakpoint, { desc = "Toggle breakpoint" })
      keymap.set("n", "<leader>rc", dap.run_to_cursor, { desc = "Debug: run to cursor" })

      -- Eval var under cursor
      keymap.set("n", "<leader>?", function()
        require("dapui").eval(nil, { enter = true })
      end, { desc = "Debug: evaluate under cursor" })

      keymap.set("n", "<F9>", dap.continue, { desc = "Debug: start/continue" })
      keymap.set("n", "<F7>", dap.step_into, { desc = "Debug: step into" })
      keymap.set("n", "<F8>", dap.step_over, { desc = "Debug: step over" })
      keymap.set("n", "<F6>", dap.step_out, { desc = "Debug: step out" })
      keymap.set("n", "<F5>", dap.step_back, { desc = "Debug: step back" })
      keymap.set("n", "<F12>", dap.restart, { desc = "Debug: restart" })
      keymap.set("n", "<F11>", dap.stop, { desc = "Debug: stop" })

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
          program = function()
            return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopAtBeginningOfMainSubprogram = false,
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
