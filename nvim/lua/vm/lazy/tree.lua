return {
  "nvim-tree/nvim-tree.lua",
  dependencies = "nvim-tree/nvim-web-devicons",
  cmd = {
    "NvimTreeToggle",
    "NvimTreeFindFileToggle",
    "NvimTreeCollapse",
    "NvimTreeRefresh",
  },
  keys = {
    { "<leader>ee", "<cmd>NvimTreeToggle<CR>", desc = "Toggle file tree" },
    { "<leader>ef", "<cmd>NvimTreeFindFileToggle<CR>", desc = "Find current file in tree" },
    { "<leader>ec", "<cmd>NvimTreeCollapse<CR>", desc = "Collapse file tree" },
    { "<leader>er", "<cmd>NvimTreeRefresh<CR>", desc = "Refresh file tree" },
  },
  config = function()
    local nvimtree = require("nvim-tree")

    vim.g.loaded_netrw = 1
    vim.g.loaded_netrwPlugin = 1
    nvimtree.setup({
      sort = {
        sorter = "case_sensitive",
      },
      view = {
        width = 35,
        relativenumber = true,
      },
      renderer = {
        group_empty = true,
        indent_markers = {
          enable = true,
        },
        icons = {
          glyphs = {
            folder = {
              arrow_closed = "🠺",
              arrow_open = "🠻",
            },
          },
        },
      },
      actions = {
        open_file = {
          window_picker = {
            enable = false,
          },
        },
      },
      filters = {
        -- dotfiles = true,
      },
      git = {
        ignore = false,
      },
    })
  end,
}
