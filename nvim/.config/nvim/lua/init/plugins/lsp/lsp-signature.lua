return {
  "ray-x/lsp_signature.nvim",
  event = "LspAttach",
  opts = {
    floating_window = false, -- no popup, only the virtual text hint
    hint_enable = true,
    hint_prefix = "",
    hint_scheme = "LspInlayHint", -- same grey as rust-analyzer inlay hints
    hint_inline = function()
      return false -- hint at end of line (true = inline at cursor, nvim 0.10+)
    end,
    handler_opts = { border = "rounded" },
  },
}
