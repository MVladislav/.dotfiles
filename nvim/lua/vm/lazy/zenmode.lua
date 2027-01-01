return {
  {
    "folke/zen-mode.nvim",
    keys = {
      { "<leader>zz", mode = "n", desc = "Zen mode (130 columns)" },
      { "<leader>zZ", mode = "n", desc = "Zen mode (80 columns, no numbers)" },
    },
    config = function()
      local zen = require("zen-mode")
      local ui = require("config.ui")

      vim.keymap.set("n", "<leader>zz", function()
        zen.setup({
          window = {
            width = 130,
            options = {},
          },
        })
        zen.toggle()
        vim.wo.wrap = false
        vim.wo.number = true
        vim.wo.rnu = true
        ui.ColorMyPencils()
      end, { desc = "Zen mode (130 columns)" })

      vim.keymap.set("n", "<leader>zZ", function()
        zen.setup({
          window = {
            width = 80,
            options = {},
          },
        })
        zen.toggle()
        vim.wo.wrap = false
        vim.wo.number = false
        vim.wo.rnu = false
        vim.opt.colorcolumn = "0"
        ui.ColorMyPencils()
      end, { desc = "Zen mode (80 columns, no numbers)" })
    end,
  },
}
