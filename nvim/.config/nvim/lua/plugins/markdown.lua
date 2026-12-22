return {
  {
    -- 書く画面は生の md、読む表示は別窓（自作。手元に ~/src/mdview.nvim があればそれを使う: lazy.lua の dev を参照）
    "TEIKOTA/mdview.nvim",
    dependencies = { "delphinus/budoux.lua" },
    keys = {
      { "<leader>mp", function() require("mdview").preview() end, desc = "mdview: md だけ ⇔ プレビューだけ" },
      { "<leader>ms", function() require("mdview").split() end, desc = "mdview: md だけ ⇔ 横並び" },
      { "<leader>mb", function() require("mdview").browser() end, desc = "mdview: ブラウザで開く" },
      { "<leader>mi", function() require("mdview").image() end, desc = "mdview: 画像を入れる" },
    },
    cmd = { "MdView", "MdViewSplit", "MdViewBrowser", "MdViewImage" },
    opts = {},
  },
  {
    -- 箇条書きの継続・番号の振り直し・チェックボックスの切り替え
    "gaoDean/autolist.nvim",
    ft = "markdown",
    config = function()
      require("autolist").setup()
      local function attach(buf)
        local function map(mode, lhs, rhs)
          vim.keymap.set(mode, lhs, rhs, { buffer = buf })
        end
        map("i", "<Tab>", "<cmd>AutolistTab<CR>")
        map("i", "<S-Tab>", "<cmd>AutolistShiftTab<CR>")
        map("i", "<CR>", "<CR><cmd>AutolistNewBullet<CR>")
        map("n", "o", "o<cmd>AutolistNewBullet<CR>")
        map("n", "O", "O<cmd>AutolistNewBulletBefore<CR>")
        map("n", "<CR>", "<cmd>AutolistToggleCheckbox<CR><CR>")
        map("n", ">>", ">><cmd>AutolistRecalculate<CR>")
        map("n", "<<", "<<<cmd>AutolistRecalculate<CR>")
        map("n", "dd", "dd<cmd>AutolistRecalculate<CR>")
      end
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "markdown",
        callback = function(ev) attach(ev.buf) end,
      })
      -- ft で読み込まれたきっかけのバッファにも当てる
      if vim.bo.filetype == "markdown" then attach(0) end
    end,
  },
}
