local parsers = {
  "bash",
  "css",
  "dockerfile",
  "git_config",
  "gitattributes",
  "gitignore",
  "html",
  "java",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "markdown",
  "python",
  "query",
  "rust",
  "templ",
  "toml",
  "typescript",
  "vim",
  "vimdoc",
  "yaml",
  "zig",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    lazy = false,
    config = function()
      require("nvim-treesitter").setup({})

      if vim.fn.executable("tree-sitter") == 1 then
        pcall(require("nvim-treesitter").install, parsers)
      else
        vim.notify_once(
          "nvim-treesitter: 'tree-sitter' CLI not found; parsers cannot be installed",
          vim.log.levels.WARN
        )
      end

      local group = vim.api.nvim_create_augroup("vm_treesitter", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        callback = function(args)
          local started = vim.treesitter.highlighter.active[args.buf] ~= nil
          if not started then
            started = pcall(vim.treesitter.start, args.buf)
          end
          if started then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })

      vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
      vim.opt.foldmethod = "expr"
      vim.opt.foldcolumn = "0"
      vim.opt.foldtext = ""
      vim.opt.foldlevel = 99
      vim.opt.foldlevelstart = 4
      vim.opt.foldnestmax = 4

      local function fold_to_level(level)
        vim.cmd("normal! zM")
        vim.wo.foldlevel = level
        vim.cmd("normal! z" .. level)
      end

      vim.keymap.set("n", "<A-k><A-0>", function() vim.cmd("normal! zR") end, { desc = "Open all folds" })
      vim.keymap.set("n", "<A-k><A-1>", function() fold_to_level(1) end, { desc = "Fold depth 1" })
      vim.keymap.set("n", "<A-k><A-2>", function() fold_to_level(2) end, { desc = "Fold depth 2" })
      vim.keymap.set("n", "<A-k><A-3>", function() fold_to_level(3) end, { desc = "Fold depth 3" })
      vim.keymap.set("n", "<A-k><A-4>", function() fold_to_level(4) end, { desc = "Fold depth 4" })
      vim.keymap.set("n", "<A-k><A-5>", function() fold_to_level(5) end, { desc = "Fold depth 5" })
    end,
  },
}
