return {
  "saghen/blink.cmp",
  version = "1.*", -- タグ付きの版なら、ビルド済みの本体が落ちてくる
  event = { "InsertEnter", "CmdlineEnter" },
  opts = {
    -- C-y で確定、C-n / C-p で選択、C-space で開く
    keymap = { preset = "default" },
    completion = {
      documentation = { auto_show = true, auto_show_delay_ms = 300 },
    },
    signature = { enabled = true },
    sources = { default = { "lsp", "path", "snippets", "buffer" } },
  },
}
