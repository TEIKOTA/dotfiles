local map = vim.keymap.set

-- 検索ハイライトを消す
map("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- ウィンドウ移動
map("n", "<C-h>", "<C-w>h", { desc = "左のウィンドウへ" })
map("n", "<C-j>", "<C-w>j", { desc = "下のウィンドウへ" })
map("n", "<C-k>", "<C-w>k", { desc = "上のウィンドウへ" })
map("n", "<C-l>", "<C-w>l", { desc = "右のウィンドウへ" })

-- 診断（LSP の警告・エラー）
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "この行の診断を表示" })

-- 折り返した行の中を j / k で動く（5j のように数字を付けたときは実際の行で動く）
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- 挿入モードでも Emacs 風にカーソルを動かす（macOS の入力欄と同じ配置）
-- <C-a>・<C-e> の既定（直前の入力を再挿入・下の行の文字を写す）は上書きする
map("i", "<C-f>", "<Right>", { desc = "1 文字右へ" })
map("i", "<C-b>", "<Left>", { desc = "1 文字左へ" })
map("i", "<C-a>", "<Home>", { desc = "行頭へ" })
map("i", "<C-e>", "<End>", { desc = "行末へ" })
