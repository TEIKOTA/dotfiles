local opt = vim.opt

-- 行番号: 今の行は実際の番号、他は距離
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true

-- インデント（.editorconfig があればそちらが優先される）
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true

-- 検索
opt.ignorecase = true
opt.smartcase = true

-- 表示
opt.wrap = false
-- カーソルはどのモードでも細い棒（置き換えと d・c などの入力待ちのときだけ下線）
opt.guicursor = "n-v-c-sm-i-ci-ve-t:ver25,r-cr-o:hor20"
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.termguicolors = true
opt.splitright = true
opt.splitbelow = true

-- 操作
opt.mouse = "a"
opt.clipboard = "unnamedplus"
opt.undofile = true
opt.updatetime = 250
opt.timeoutlen = 400
