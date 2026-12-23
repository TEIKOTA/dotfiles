# ログインシェルで 1 回だけ読む: PATH の土台
# （対話シェルの設定は .zshrc → ~/.config/zsh/*.zsh）

# Homebrew（Apple Silicon）
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# ユーザーの bin: claude / codex の公式インストーラー、uv tool で入れたコマンド
export PATH="$HOME/.local/bin:$PATH"
# ブラウザを開くツール（gh・Python など）も open を使う。ssh 先では ~/.local/bin/open が手元の Mac のブラウザへ回す（lopen）
export BROWSER=open
# 外部のエディタを開くツール（Claude Code の Ctrl+G・git など）は nvim を使う
export EDITOR=nvim

# OrbStack（docker などのコマンドと補完）
source ~/.orbstack/shell/init.zsh 2>/dev/null || :

# 端末ごとの追加（gitignore 済み）
[[ -f ~/.zprofile.local ]] && source ~/.zprofile.local
