return {
  "nvim-telescope/telescope.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
    { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    "nvim-telescope/telescope-ui-select.nvim",
  },
  config = function()
    local telescope = require("telescope")
    local actions = require("telescope.actions")

    telescope.setup({
      defaults = {
        path_display = { "smart" },
        -- Lua patterns matched anywhere in the path, so anchor each name as a
        -- whole directory: a bare "build" would also hide build.zig, and an
        -- unescaped "." matches any character (".git" hid .gitignore).
        file_ignore_patterns = {
          "^%.git/",
          "/%.git/",
          "^%.idea/",
          "/%.idea/",
          "^%.vscode/",
          "/%.vscode/",
          "^%.cache/",
          "/%.cache/",
          "^target/",
          "/target/",
          "^build/",
          "/build/",
          "^include/",
          "/include/",
          "^%.zig%-cache/",
          "/%.zig%-cache/",
          "^zig%-out/",
          "/zig%-out/",
        },
        mappings = {
          i = {
            ["<C-k>"] = actions.move_selection_previous,
            ["<C-j>"] = actions.move_selection_next,
            ["<C-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
          },
        },
      },
      extensions = {
        ["ui-select"] = {
          require("telescope.themes").get_cursor(),
        },
      },
    })

    telescope.load_extension("fzf")
    telescope.load_extension("ui-select")

    -- set keymaps
    local keymap = vim.keymap
    local builtin = require("telescope.builtin")

    keymap.set("n", "<leader>ff", function()
      builtin.find_files({ hidden = true })
    end, { desc = "Fuzzy find files" })

    keymap.set("n", "<leader>fs", function()
      builtin.live_grep({
        additional_args = function()
          return { "--hidden" }
        end,
      })
    end, { desc = "Find string" })

    keymap.set("n", "<leader>fr", builtin.oldfiles, { desc = "Fuzzy find recent files" })
    keymap.set("n", "<leader>fc", builtin.grep_string, { desc = "Find string under cursor" })
    keymap.set("n", "<leader>fg", builtin.git_files, { desc = "Fuzzy search for files tracked by Git" })
    keymap.set("n", "<leader>qf", builtin.quickfix, { desc = "Lists items in the quickfix list" })
    keymap.set("n", "<leader>xx", builtin.diagnostics, { desc = "Workspace diagnostics" })
  end,
}
