return {
  "kdheepak/lazygit.nvim",
  cmd = { "LazyGit", "LazyGitCurrentFile", "LazyGitFilter", "LazyGitFilterCurrentFile" },
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = {
    { "<leader>gg", "<cmd>LazyGit<cr>", desc = "lazygit を開く" },
    { "<leader>gf", "<cmd>LazyGitCurrentFile<cr>", desc = "lazygit（現在ファイルのリポジトリ）" },
    { "<leader>gl", "<cmd>LazyGitFilterCurrentFile<cr>", desc = "現在ファイルのコミット履歴" },
  },
}
