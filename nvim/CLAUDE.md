# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a Neovim configuration managed as a dotfile, structured for stow deployment. The actual config lives at `.config/nvim/` and is symlinked to `~/.config/nvim/` via GNU Stow.

## Lua Formatting

All Lua files use StyLua for formatting (configured in `.config/nvim/.stylua.toml`):
- 2-space indentation, spaces (not tabs)

Format a file: `stylua <file.lua>`

## Architecture

### Load Order

`init.lua` → `init.config` (keymaps + vim options) → `init.lazy` (plugin manager bootstrap + load)

### Plugin Layout

All plugins live under `lua/init/plugins/`. Lazy.nvim auto-imports everything from `init.plugins` and `init.plugins.lsp` as separate import groups.

Each plugin file returns a single spec table (or a list of tables for multi-plugin files like `dap.lua`).

### LSP Setup

LSP is split into two files:
- `plugins/lsp/mason.lua` — installs LSPs and tools via Mason (`ensure_installed` lists). `automatic_enable` excludes `jdtls`, which nvim-jdtls starts itself.
- `plugins/lsp/lspconfig.lua` — configures per-server settings via `vim.lsp.config()`, sets diagnostic display via `vim.diagnostic.config()`, and attaches keymaps via `LspAttach` autocmd

Nvim 0.11+ provides `grn` (rename), `gra` (code action), `grr` (references), `gri` (implementation), `grt` (type definition), `grx` (codelens), `gO` (symbols), `K` (hover) and `i_CTRL-S` (signature help) by default. The `LspAttach` block only adds mappings that layer a Telescope picker on top; `grr` is overridden to open Telescope references, and normal-mode `gra` is overridden to pass a whole-line `range` — without a range, `vim.lsp.buf.code_action()` only sends diagnostics under the cursor column, so fixes for the rest of the line never show up. `telescope-ui-select` (cursor theme) replaces `vim.ui.select`, so code actions and any other select prompt open as a Telescope float.

which-key sets `timeoutlen=1500`, so never map a key that is a prefix of another (e.g. bare `gr` next to the builtin `grn`/`gra`, or a bare `<leader>d` next to the `<leader>dX` debug group) — the shorter one fires only after the timeout. This is why the line-diagnostics float lives on `<leader>xd`.

Python is split across two servers: `ruff` (lint, quick-fixes, import sorting) and `basedpyright` (types, `typeCheckingMode = "standard"`). `basedpyright.disableOrganizeImports` is on so ruff owns imports, and ruff's `hoverProvider` is disabled so basedpyright owns hover. This replaced `pylsp`.

Java uses `nvim-jdtls` (dedicated plugin, `plugins/lsp/java.lua`) instead of the standard mason-lspconfig path — it starts jdtls manually with workspace isolation per project.

### Formatting

`conform.nvim` handles format-on-save and `<leader>fm`. Formatters are installed through Mason (mason-tool-installer). Python uses `ruff` (both `ruff_format` and `ruff_organize_imports`); Java uses `google-java-format`; C/C++ uses `clang-format` (style from `~/.clang-format`, stowed from the dotfiles `clang-format` package: LLVM base, 120 columns, no single-line short functions; a project's own `.clang-format` takes precedence); sh/bash use `shfmt`; TOML uses `taplo` (same binary as the LSP); most web formats use `prettier`; Lua uses `stylua`.

### Treesitter

`nvim-treesitter` tracks the **`main`** branch (upstream froze `master`). There is no
`nvim-treesitter.configs` any more: `nvim-treesitter.lua` installs parsers with
`require("nvim-treesitter").install()` and enables highlighting/indent per buffer from a
`FileType` autocmd via `vim.treesitter.start()`. Parsers not in `ensure_installed` are
installed on demand, replacing the old `auto_install`. `nvim-ts-autotag` is a standalone
spec now — configuring it through nvim-treesitter is deprecated.

**`main` requires the `tree-sitter` CLI.** Unlike `master`, which shipped pre-generated
parser sources, `main` compiles every parser with `tree-sitter build`. The CLI is
installed via mason-tool-installer (`tree-sitter-cli`); `pacman -S tree-sitter-cli`
works too. Without it the spec warns and falls back to the parsers Nvim bundles
(c, lua, markdown, markdown_inline, query, vim, vimdoc) instead of erroring.

### File explorer (oil.nvim)

`oil.lua` replaces netrw (`default_file_explorer = true`), so it is `lazy = false` — it has to be
loaded to claim directory buffers such as `nvim .`. A directory opens as an editable buffer: rename
by editing a line, delete with `dd`, create with a new line (trailing `/` for a directory), then
`:w` to apply. Deletes go to the freedesktop trash (`delete_to_trash`); edits that only rename or
create skip the confirmation prompt (`skip_confirm_for_simple_edits`). Hidden files are shown.

Oil's default `<C-h>`/`<C-l>` (horizontal split / refresh) are disabled because vim-tmux-navigator
owns them; `<C-x>` opens in a horizontal split instead, and `watch_for_changes` makes a manual
refresh unnecessary. Don't map refresh to `<C-r>` — it would shadow redo in a buffer that exists
to be edited.

### DAP (Debugging)

`dap.lua` configures nvim-dap + dapui. C/C++ use GDB's own DAP server (`gdb --interpreter=dap`,
GDB 14+). Java debug is set up in `java.lua` via `jdtls.dap.setup_dap_main_class_configs()`.

C/C++ ships three configurations: `Launch`, `Launch (with arguments)` and `Attach to process`
(`dap.utils.pick_process`). Both launch configs resolve `program` through `pick_program()`, which
scans the first non-empty of `build/`, `cmake-build-debug/`, `cmake-build-release/`, `out/`,
`bin/`, `target/` (falling back to cwd), keeps files with an executable bit, drops script/library
extensions and `.git`/`CMakeFiles`/`node_modules`/`.cache` paths, and sorts by mtime so the
binary you just built is first. The previous pick for that cwd is pinned to the top as `(last)`.
The picker is `dap.ui.pick_one`, so it renders as a Telescope float through telescope-ui-select.
Arguments are remembered per cwd and pre-filled on the next prompt.

A project can skip the prompts entirely: nvim-dap reads `.vscode/launch.json` on demand (no
`load_launchjs` call needed), and entries with `"type": "gdb"` use the adapter defined here.

The UI opens on launch/attach and closes when the session terminates or the program exits —
dapui empties its panes at that point, so leaving them open only left blank windows. A crash
(signal) is a *stop*, not an exit, so the UI stays up to inspect it. `<leader>du` toggles it
manually.

GDB's DAP `evaluate` treats the repl context as GDB *commands*, so typing `s` or `x` in the REPL
runs step/examine instead of printing a variable. Use `<leader>de` (dapui eval, watch context) or
the Scopes pane for variables.

`dap.step_back` is deliberately unmapped — it needs `record` enabled in GDB first, so the key just
errored in normal use.

## Key Mappings Reference

Leader key is `<Space>`.

| Key | Action |
|-----|--------|
| `<leader>ff` | Fuzzy find files (hidden included) |
| `<leader>fs` | Live grep (hidden included) |
| `<leader>fg` | Git-tracked files |
| `<leader>fc` | Grep string under cursor |
| `<leader>fr` | Recent files |
| `-` | Oil: open parent directory of current file |
| `<leader>pv` / `<leader>pf` | Oil in current window / floating window |
| `gra` | Code actions for whole line (normal) / selection (visual), Telescope float |
| `grn` | Rename (Nvim builtin) |
| `<leader>fm` | Format file/range |
| `<leader>tt/tT/ta` | Run nearest/file/suite test (via vim-test + vimux) |
| `<leader>b` | Toggle breakpoint (alias of `<leader>db`) |
| `<leader>db` / `<leader>dB` / `<leader>dp` | Toggle breakpoint / conditional breakpoint / log point |
| `<leader>dL` / `<leader>dC` | List breakpoints in quickfix / clear all breakpoints |
| `<leader>dc` / `<leader>dr` | DAP run to cursor / re-run last session |
| `<leader>de` / `<leader>du` | Evaluate under cursor (n, v) / toggle DAP UI |
| `<F9>/<F7>/<F8>/<F6>` | DAP continue/step-into/step-over/step-out |
| `<F12>/<F11>` | DAP restart/terminate |
| `<leader>u` | Undo tree (builtin `:Undotree`) |
| `<leader>sm` | Maximize/restore split |
| `<leader>ih` | Toggle inlay hints (buffer) |
| `grr` | References (Telescope) |
| `<leader>xd` | Line diagnostics float |
| `<leader>xx` | Diagnostics picker, all buffers (Telescope) |
| `<leader>xw` | Load workspace diagnostics from the LSP |

## Plugins deliberately not installed

These were removed because core Neovim covers them; don't re-add without a reason:
`Comment.nvim` (builtin `gc`/`gcc`), `undotree` (builtin `:Undotree`, needs
`:packadd nvim.undotree`), `dressing.nvim` (archived upstream), `vim-maximizer`
(replaced by the `<leader>sm` keymap), `trouble.nvim` (Telescope `diagnostics`/`quickfix`
pickers and `:copen`/`:lopen` cover it).

## Folding

Global `foldmethod=expr` with `foldexpr=v:lua.vim.treesitter.foldexpr()` and `foldlevel=99`
(folds start open). Safe as a global default: `foldexpr` returns `"0"` for buffers with no
parser rather than erroring.

## Remote-plugin providers

perl/ruby/node/python3 providers are all disabled in `config/setup.lua` — nothing here uses
an rplugin, and disabling them skips the interpreter probes and clears `:checkhealth`.
Re-enable by removing the matching `vim.g.loaded_*_provider` line.

## Clipboard

macOS uses `pbcopy/pbpaste`; Linux uses `wl-clipboard` (Wayland). Configured in `config/setup.lua`.
