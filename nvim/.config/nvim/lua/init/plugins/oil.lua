return {
  "stevearc/oil.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  -- oil must load at startup to take over directory buffers (e.g. `nvim .`)
  lazy = false,
  config = function()
    local oil = require("oil")

    oil.setup({
      default_file_explorer = true,
      columns = { "icon" },
      delete_to_trash = true,
      skip_confirm_for_simple_edits = true,
      watch_for_changes = true,
      view_options = {
        show_hidden = true,
      },
      keymaps = {
        -- <C-h>/<C-l> are used by vim-tmux-navigator
        ["<C-h>"] = false,
        ["<C-l>"] = false,
        ["<C-x>"] = { "actions.select", opts = { horizontal = true } },
        ["q"] = { "actions.close", mode = "n" },
      },
    })

    local keymap = vim.keymap

    keymap.set("n", "-", "<cmd>Oil<CR>", { desc = "Open parent directory" })
    keymap.set("n", "<leader>pv", "<cmd>Oil<CR>", { desc = "Open file explorer" })
    keymap.set("n", "<leader>pf", oil.toggle_float, { desc = "Toggle floating file explorer" })
  end,
}
