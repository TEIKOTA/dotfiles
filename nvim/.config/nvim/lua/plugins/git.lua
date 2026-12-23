return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    on_attach = function(bufnr)
      local gs = require("gitsigns")
      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
      end
      map("n", "]h", function() gs.nav_hunk("next") end, "次の変更箇所")
      map("n", "[h", function() gs.nav_hunk("prev") end, "前の変更箇所")
      map("n", "<leader>hp", gs.preview_hunk, "変更箇所をプレビュー")
      map("n", "<leader>hr", gs.reset_hunk, "変更箇所を取り消す")
      map("n", "<leader>hs", gs.stage_hunk, "変更箇所をステージ")
      -- 選んだ行だけをステージ・取り消し
      local function selected() return { vim.fn.line("."), vim.fn.line("v") } end
      map("x", "<leader>hr", function() gs.reset_hunk(selected()) end, "選んだ行の変更を取り消す")
      map("x", "<leader>hs", function() gs.stage_hunk(selected()) end, "選んだ行をステージ")
      map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "この行の blame")
      map("n", "<leader>hB", gs.toggle_current_line_blame, "blame を行末に表示（切替）")
      map("n", "<leader>hd", gs.diffthis, "差分を表示")
    end,
  },
}
