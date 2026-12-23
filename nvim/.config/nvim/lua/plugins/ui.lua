return {
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      spec = {
        { "<leader>f", group = "検索" },
        { "<leader>c", group = "コード" },
        { "<leader>g", group = "Git（lazygit）" },
        { "<leader>h", group = "Git の変更箇所" },
        { "<leader>m", group = "Markdown" },
      },
    },
  },
  {
    "karb94/neoscroll.nvim",
    event = "VeryLazy",
    opts = {},
  },
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash でジャンプ" },
      { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash で構文単位に選択" },
      { "r", mode = "o", function() require("flash").remote() end, desc = "離れた場所に操作" },
    },
  },
}
