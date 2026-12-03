return {
  "neovim/nvim-lspconfig",
  event = { "BufReadPre", "BufNewFile" },
  dependencies = {
    "hrsh7th/cmp-nvim-lsp",
  },
  config = function()
    local keymap = vim.keymap
    vim.api.nvim_create_autocmd("LspAttach", {
      group = vim.api.nvim_create_augroup("UserLspConfig", {}),
      callback = function(event)
        local opts = { buffer = event.buf, silent = true }

        opts.desc = "Show LSP references"
        keymap.set("n", "grr", "<cmd>Telescope lsp_references<CR>", opts)

        opts.desc = "Code actions for current line"
        keymap.set("n", "gra", function()
          local row = vim.api.nvim_win_get_cursor(0)[1]
          local line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1]
          vim.lsp.buf.code_action({
            range = { start = { row, 0 }, ["end"] = { row, math.max(#line - 1, 0) } },
          })
        end, opts)

        opts.desc = "Go to declaration"
        keymap.set("n", "gD", vim.lsp.buf.declaration, opts)

        opts.desc = "Show LSP definitions"
        keymap.set("n", "gd", "<cmd>Telescope lsp_definitions<CR>", opts)

        opts.desc = "Show LSP implementations"
        keymap.set("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts)

        opts.desc = "Show buffer diagnostics"
        keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts)

        opts.desc = "Show line diagnostics"
        keymap.set("n", "<leader>xd", vim.diagnostic.open_float, opts)

        opts.desc = "Go to previous diagnostic"
        keymap.set("n", "<leader>ep", function()
          vim.diagnostic.jump({ count = -1, float = true })
        end, opts)

        opts.desc = "Go to next diagnostic"
        keymap.set("n", "<leader>en", function()
          vim.diagnostic.jump({ count = 1, float = true })
        end, opts)

        opts.desc = "Workspace diagnostics"
        keymap.set("n", "<leader>xw", vim.lsp.buf.workspace_diagnostics, opts)

        opts.desc = "Restart LSP"
        keymap.set("n", "<leader>rs", "<cmd>LspRestart<CR>", opts)
      end,
    })

    vim.diagnostic.config({
      severity_sort = true,
      underline = true,
      virtual_text = { spacing = 2, prefix = "●" },
      virtual_lines = { current_line = true },
      float = { border = "rounded", source = true },
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = " ",
          [vim.diagnostic.severity.WARN] = " ",
          [vim.diagnostic.severity.HINT] = "󰠠 ",
          [vim.diagnostic.severity.INFO] = " ",
        },
      },
    })

    local capabilities = require("cmp_nvim_lsp").default_capabilities()

    vim.lsp.config("*", {
      capabilities = capabilities,
    })

    vim.lsp.config("lua_ls", {
      settings = {
        Lua = {
          diagnostics = {
            globals = { "vim" },
          },
          completion = {
            callSnippet = "Disable", -- insert `foo()` without argument placeholders
          },
        },
      },
    })

    -- Insert `foo()` instead of `foo(arg1, arg2)`; nvim-autopairs adds the brackets
    -- and lsp_signature.nvim shows the parameters as virtual text.
    vim.lsp.config("clangd", {
      cmd = {
        "clangd",
        "--function-arg-placeholders=false",
      },
    })

    vim.lsp.config("zls", {
      settings = {
        zls = {
          enable_argument_placeholders = false,
        },
      },
    })

    vim.lsp.config("rust_analyzer", {
      on_attach = function(_, bufnr)
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
      end,
      settings = {
        ["rust-analyzer"] = {
          checkOnSave = true,
          check = {
            command = "clippy",
          },
          completion = {
            callable = {
              snippets = "none", -- no argument placeholders
            },
          },
          procMacro = {
            enable = true,
          },
          cargo = {
            buildScripts = {
              enable = true,
            },
          },
        },
      },
    })

    vim.lsp.config("basedpyright", {
      settings = {
        basedpyright = {
          disableOrganizeImports = true,
          analysis = {
            typeCheckingMode = "standard",
          },
        },
      },
    })

    vim.lsp.config("ruff", {
      on_attach = function(client)
        client.server_capabilities.hoverProvider = false
      end,
    })

    vim.lsp.config("yamlls", {
      settings = {
        yaml = {
          schemas = {
            kubernetes = "*/k8s/*",
            ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
          },
        },
      },
    })

    vim.lsp.config("neocmake", {
      init_options = {
        format = { enable = true },
        lint = { enable = true },
        scan_cmake_in_package = { enable = true },
      },
    })
  end,
}
