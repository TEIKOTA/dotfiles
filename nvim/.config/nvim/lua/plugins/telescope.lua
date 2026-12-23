return {
  "nvim-telescope/telescope.nvim",
  cmd = "Telescope",
  dependencies = {
    "nvim-lua/plenary.nvim",
    { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
  },
  keys = {
    { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "ファイルを探す" },
    { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "文字で探す（grep）" },
    { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "開いているバッファ" },
    { "<leader>fr", "<cmd>Telescope oldfiles<CR>", desc = "最近開いたファイル" },
    { "<leader>fk", "<cmd>Telescope keymaps<CR>", desc = "キーの一覧" },
    { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "ヘルプ" },
    { "<leader>fd", "<cmd>Telescope diagnostics<CR>", desc = "診断の一覧" },
    { "<leader>fs", "<cmd>Telescope lsp_document_symbols<CR>", desc = "このファイルのシンボル" },
  },
  config = function()
    require("telescope").setup({
      pickers = {
        find_files = { hidden = true, file_ignore_patterns = { "^.git/" } },
      },
    })
    require("telescope").load_extension("fzf")
  end,
}
