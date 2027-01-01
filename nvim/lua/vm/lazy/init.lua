return {
  {
    "nvim-lua/plenary.nvim",
    lazy = true,
  },
  {
    "eandrju/cellular-automaton.nvim",
    keys = {
      { "<leader>fml1", "<cmd>CellularAutomaton make_it_rain<CR>", desc = "Cellular automaton: make it rain" },
      { "<leader>fml2", "<cmd>CellularAutomaton game_of_life<CR>", desc = "Cellular automaton: game of life" },
    },
  },
}
