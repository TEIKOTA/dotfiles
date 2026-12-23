return {
  "stevearc/conform.nvim",
  event = "BufWritePre",
  cmd = "ConformInfo",
  keys = {
    { "<leader>cf", function() require("conform").format({ async = true }) end, mode = { "n", "x" }, desc = "フォーマット" },
  },
  opts = {
    formatters_by_ft = {
      lua = { "stylua" },
      javascript = { "prettier" },
      javascriptreact = { "prettier" },
      typescript = { "prettier" },
      typescriptreact = { "prettier" },
      json = { "prettier" },
      css = { "prettier" },
      markdown = { "prettier" },
      yaml = { "prettier" },
      python = { "ruff_organize_imports", "ruff_format" },
    },
    formatters = {
      -- prettier の設定ファイルがないプロジェクトでは動かさない
      prettier = { require_cwd = true },
    },
    -- LSP のフォーマットには頼らない（ts_ls が勝手に整形しないように）
    default_format_opts = { lsp_format = "never" },
    format_on_save = function(bufnr)
      -- Python は保存時には整形しない（<leader>cf で手動）
      if vim.bo[bufnr].filetype == "python" then return end
      return { timeout_ms = 1000 }
    end,
  },
}
