-- main ブランチ（0.12 向けの書き直し版）。パーサーのビルドに tree-sitter CLI を使う
local parsers = {
  "typescript", "tsx", "javascript", "jsdoc", "json",
  "lua", "luadoc", "vim", "vimdoc", "query",
  "markdown", "markdown_inline",
  "html", "css", "yaml", "bash",
  "python",
}

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    require("nvim-treesitter").install(parsers)
    vim.api.nvim_create_autocmd("FileType", {
      callback = function(ev)
        -- パーサーがある言語だけハイライトとインデントを有効にする
        if pcall(vim.treesitter.start, ev.buf) then
          vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
