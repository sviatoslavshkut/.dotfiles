return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local ok, ts = pcall(require, "nvim-treesitter")
    if not ok or type(ts.get_installed) ~= "function" then
      vim.schedule(function()
        vim.notify(
          "nvim-treesitter is still on the old `master` checkout.\n"
            .. "Run  :Lazy update nvim-treesitter  then  :TSUpdate  to finish the switch to `main`.",
          vim.log.levels.WARN
        )
      end)
      return
    end
    ts.setup()

    local ensure_installed = {
      "bash",
      "c",
      "cpp",
      "dockerfile",
      "gitignore",
      "go",
      "java",
      "lua",
      "markdown",
      "markdown_inline",
      "python",
      "query",
      "regex",
      "rust",
      "toml",
      "vim",
      "vimdoc",
      "yaml",
    }

    local installed = {}
    for _, lang in ipairs(ts.get_installed()) do
      installed[lang] = true
    end

    local function have_cli()
      return vim.fn.executable("tree-sitter") == 1
    end

    vim.schedule(function()
      if not have_cli() then
        vim.notify(
          "tree-sitter CLI not found; parsers cannot be built.\n"
            .. "Run :MasonInstall tree-sitter-cli (or: pacman -S tree-sitter-cli), then :TSUpdate.",
          vim.log.levels.WARN
        )
        return
      end
      local missing = vim.tbl_filter(function(lang)
        return not installed[lang]
      end, ensure_installed)
      if #missing > 0 then
        ts.install(missing)
      end
    end)

    ---@return boolean started
    local function enable(buf, lang)
      if not vim.api.nvim_buf_is_valid(buf) then
        return false
      end
      if not pcall(vim.treesitter.start, buf, lang) then
        return false
      end
      -- zig's indents.scm returns 0 on a blank line inside a struct; the builtin GetZigIndent is right
      if lang ~= "zig" then
        vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
      return true
    end

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("TreesitterStart", {}),
      callback = function(ev)
        local lang = vim.treesitter.language.get_lang(ev.match)
        if not lang then
          return
        end

        if enable(ev.buf, lang) then
          return
        end

        if have_cli() and vim.list_contains(ts.get_available(), lang) then
          ts.install(lang):await(function()
            installed[lang] = true
            vim.schedule(function()
              enable(ev.buf, lang)
            end)
          end)
        end
      end,
    })
  end,
}
