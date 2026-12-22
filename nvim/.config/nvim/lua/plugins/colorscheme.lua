-- 配色: GitHub の公式配色（github-nvim-theme）。Ghostty の配色（github-*-tuned）と同じ背景にそろえる
-- 明暗は macOS の外観に従う（Ghostty も同じく macOS の外観で切り替わる）。起動時と、nvim に戻ってきたとき
-- （FocusGained）に外観を読み直す。macOS 以外（ssh 先など）では Neovim が端末から読み取った 'background' に従う
-- Kanagawa をやめた理由は ghostty/.config/ghostty/config の配色の節

-- Ghostty のテーマと同じ背景（ghostty/.config/ghostty/themes/github-*-tuned）
local BG = { light = "#f6f8fa", dark = "#161b22" }

--- macOS の外観。ダークなら "dark"、ライトなら "light"、macOS でなければ nil
local function system_appearance()
  if vim.fn.has("mac") == 0 then
    return nil
  end
  -- ダークのときだけ AppleInterfaceStyle = Dark がある（ライトではキーが無く、終了コードが 0 以外）
  local r = vim.system({ "defaults", "read", "-g", "AppleInterfaceStyle" }, { text = true }):wait()
  return (r.code == 0 and r.stdout:match("Dark")) and "dark" or "light"
end

local function apply()
  local mode = system_appearance() or vim.o.background
  local name = mode == "light" and "github_light_default" or "github_dark_default"
  if vim.g.colors_name ~= name then
    vim.cmd.colorscheme(name) -- 'background' も配色に合わせて設定される
  end
end

return {
  "projekt0n/github-nvim-theme",
  name = "github-theme",
  lazy = false,
  priority = 1000,
  config = function()
    require("github-theme").setup({
      specs = {
        -- bg1 がエディタ本体の背景
        github_light_default = { bg1 = BG.light },
        github_dark_default = { bg1 = BG.dark },
      },
    })
    apply()
    vim.api.nvim_create_autocmd("FocusGained", { callback = apply })
  end,
}
