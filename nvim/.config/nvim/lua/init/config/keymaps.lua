vim.g.mapleader = " "

local keymap = vim.keymap

-- delete single character without copying into register
keymap.set("n", "x", '"_x', { desc = "Delete single character without copying into register" })
keymap.set("n", "<leader>pv", vim.cmd.Ex, { desc = "Go to netrw" })

keymap.set("n", "<leader>nh", ":nohl<CR>", { desc = "Clear search highlights" })

keymap.set("n", "<leader>sv", "<C-w>v", { desc = "Split window vertically" })
keymap.set("n", "<leader>sh", "<C-w>s", { desc = "Split window horizontally" })
keymap.set("n", "<leader>se", "<C-w>=", { desc = "Make splits equal size" })
keymap.set("n", "<leader>sc", "<cmd>close<CR>", { desc = "Close current split" })

keymap.set("", "<leader>y", '"+y', { desc = "yank to clipboard" }) -- e.g: <leader>yy will yank current line to os clipboard
keymap.set("", "<leader>Y", '"+y$', { desc = "Yank until EOL to clipboard" })
keymap.set("", "<leader>P", '"+P', { desc = "Paste before cursor from clipboard" })

keymap.set("n", "<leader>u", function()
  vim.cmd("packadd nvim.undotree")
  vim.cmd("Undotree")
end, { desc = "Show undo tree" })

keymap.set("n", "<leader>sm", function()
  if vim.t.maximized then
    vim.cmd("wincmd =")
    vim.t.maximized = nil
  else
    vim.cmd("wincmd _")
    vim.cmd("wincmd |")
    vim.t.maximized = true
  end
end, { desc = "Maximize/minimize a split" })

keymap.set("n", "<leader>ih", function()
  local buf = vim.api.nvim_get_current_buf()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), { bufnr = buf })
end, { desc = "Toggle inlay hints" })
