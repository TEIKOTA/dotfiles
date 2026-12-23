local augroup = vim.api.nvim_create_augroup("user_config", { clear = true })

-- ヤンクした範囲を一瞬光らせる
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup,
  callback = function() vim.hl.on_yank() end,
})

-- 挿入モードを抜けたら日本語入力を英数に戻す
if vim.fn.executable("macism") == 1 then
  vim.api.nvim_create_autocmd("InsertLeave", {
    group = augroup,
    callback = function() vim.system({ "macism", "com.apple.keylayout.ABC" }) end,
  })
end

-- LSP が付いたバッファだけで使うキー
vim.api.nvim_create_autocmd("LspAttach", {
  group = augroup,
  callback = function(ev)
    local function map(lhs, rhs, desc, mode)
      vim.keymap.set(mode or "n", lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    map("gd", vim.lsp.buf.definition, "定義へ移動")
    map("<leader>ca", vim.lsp.buf.code_action, "コードアクション", { "n", "x" })
    map("<leader>cr", vim.lsp.buf.rename, "名前を変更")
    -- K（ホバー）、grr（参照）、gri（実装）、]d / [d（診断の移動）は標準で使える
  end,
})

-- 文章のファイルだけ長い行を折り返す（コードは options.lua で折り返さない）
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "markdown", "text", "gitcommit" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
  end,
})
