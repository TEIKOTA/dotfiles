local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({ { "lazy.nvim の取得に失敗しました:\n", "ErrorMsg" }, { out } }, true, {})
    return
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = { { import = "plugins" } },
  install = { colorscheme = { "github_dark_default" } },
  rocks = { enabled = false }, -- luarocks が要るプラグインは使っていない
  -- 自作プラグイン（TEIKOTA/*）は、手元の作業コピー（~/src/<名前>）があればそれを使い、無ければ GitHub から取る
  dev = { path = "~/src", patterns = { "TEIKOTA" }, fallback = true },
  checker = { enabled = false },
  change_detection = { notify = false },
})
