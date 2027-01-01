return {
  {
    "rose-pine/neovim",
    name = "rose-pine",
    priority = 1000,
    lazy = false,
    config = function()
      require("rose-pine").setup({
        styles = {
          italic = false,
          transparency = true,
        },
      })
      require("config.ui").ColorMyPencils("rose-pine")
    end,
  },
  {
    "folke/tokyonight.nvim",
    name = "tokyonight",
    priority = 1000,
    lazy = true,
    config = function()
      require("tokyonight").setup({
        style = "storm",        -- storm, moon, night, or day
        transparent = true,     -- Disable setting the background color
        terminal_colors = true, -- Colors used for :terminal
        styles = {
          comments = { italic = false },
          keywords = { italic = false },
          sidebars = "dark",
          floats = "dark",
        },
      })
      -- require("config.ui").ColorMyPencils("tokyonight")
    end,
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    lazy = true,
    config = function()
      require("catppuccin").setup({
        flavour = "mocha", -- latte, frappe, macchiato, mocha
        transparent_background = true,
        integrations = {
          cmp = true,
          gitsigns = true,
          harpoon = true,
          mason = true,
          telescope = true,
          treesitter = true,
          treesitter_context = true,
          lsp_trouble = false,
          markdown = true,
          fidget = true,
        },
      })
      -- require("config.ui").ColorMyPencils("catppuccin")
    end,
  },
}
