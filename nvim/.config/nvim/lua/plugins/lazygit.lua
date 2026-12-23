return {
  "kdheepak/lazygit.nvim",
  cmd = { "LazyGit", "LazyGitCurrentFile", "LazyGitFilter", "LazyGitFilterCurrentFile" },
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = {
    { "<leader>gg", "<cmd>LazyGit<cr>", desc = "lazygit を開く" },
    { "<leader>gG", "<cmd>LazyGitCurrentFile<cr>", desc = "lazygit（現在ファイルのリポジトリ）" },
    { "<leader>gf", "<cmd>LazyGitFilterCurrentFile<cr>", desc = "現在ファイルのコミット履歴" },
    { "<leader>gl", "<cmd>LazyGitFilter<cr>", desc = "リポジトリ全体のコミット履歴" },
  },
}
