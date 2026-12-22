return {
  {
    "mason-org/mason.nvim",
    lazy = false,
    opts = {},
  },
  {
    -- 入れたいサーバーとフォーマッターをここに書いておくと自動で入る
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = "VeryLazy",
    opts = {
      ensure_installed = {
        "typescript-language-server",
        "eslint-lsp",
        "lua-language-server",
        "marksman",
        "basedpyright",
        "ruff",
        "stylua",
        "prettier",
      },
    },
  },
  {
    -- サーバーごとの既定値（lsp/*.lua）を借りるためだけに入れる
    "neovim/nvim-lspconfig",
    dependencies = { "mason-org/mason.nvim", "saghen/blink.cmp" },
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
          },
        },
      })

      vim.lsp.enable({ "ts_ls", "eslint", "lua_ls", "marksman", "basedpyright", "ruff" })

      -- 型のチェックは basedpyright、文法の指摘と整形は ruff に任せる
      vim.lsp.config("basedpyright", {
        settings = { basedpyright = { analysis = { typeCheckingMode = "standard" } } },
      })

      vim.diagnostic.config({
        severity_sort = true,
        virtual_text = true,
        float = { border = "rounded" },
      })
    end,
  },
}
