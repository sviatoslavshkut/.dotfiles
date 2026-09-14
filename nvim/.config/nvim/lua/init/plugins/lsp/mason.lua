return {
  "mason-org/mason.nvim",
  dependencies = {
    "neovim/nvim-lspconfig",
    "mason-org/mason-lspconfig.nvim",
    "WhoIsSethDaniel/mason-tool-installer.nvim",
  },
  config = function()
    local mason = require("mason")
    local mason_lspconfig = require("mason-lspconfig")
    local mason_tool_installer = require("mason-tool-installer")

    mason.setup({
      ui = {
        icons = {
          package_installed = "✓",
          package_pending = "➜",
          package_uninstalled = "✗",
        },
      },
    })

    mason_lspconfig.setup({
      ensure_installed = {
        "lua_ls",
        "jsonls",
        "neocmake",
        "marksman",
        "rust_analyzer",
        "taplo",
        "yamlls",
        "bashls",
        "dockerls",
        "jdtls",
        "clangd",
        "zls",
        "glsl_analyzer",
        "ruff",
        "basedpyright",
      },
      automatic_enable = { exclude = { "jdtls" } },
    })

    mason_tool_installer.setup({
      ensure_installed = {
        "stylua",
        "google-java-format",
        "clang-format",
        "prettier",
        "java-debug-adapter",
        "ruff",
        "shfmt",
        "tree-sitter-cli",
      },
    })
  end,
}
