#!/bin/bash
# 新しい Mac（または初期化した Mac）を、この dotfiles の状態にする。何度実行しても同じ結果になるように書いている。
#
#   git clone https://github.com/TEIKOTA/dotfiles.git ~/dotfiles && ~/dotfiles/setup.sh
#
# 途中で止まったら、表示に従って対処してからもう一度実行すればよい。
# macOS 標準の bash 3.2 で動くように書いている（brew の bash はこの後で入る）。
set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
ask() { # ask "質問" → y なら 0
  printf '%s [y/N] ' "$1"
  read -r a </dev/tty || return 1
  [ "$a" = y ] || [ "$a" = Y ]
}

[ "$(uname -s)" = Darwin ] || { echo "macOS 専用です" >&2; exit 1; }

step "Xcode Command Line Tools"
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  echo "インストールの画面が出ます。終わったら ./setup.sh をもう一度実行してください"
  exit 1
fi
echo "入っている"

step "Homebrew"
if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ]; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
echo "$(brew --version | head -1)"

step "Brewfile（共通）"
brew bundle --file "$DOTFILES/Brewfile"
if [ -f "$DOTFILES/Brewfile.local" ]; then
  step "Brewfile.local（この Mac だけ）"
  brew bundle --file "$DOTFILES/Brewfile.local"
fi

step "資料用のフォント（Noto Sans JP の太さ別のファイル。brew には可変フォント版しかない）"
"$DOTFILES/scripts/fonts.sh" || echo "入れられなかった。あとで scripts/fonts.sh を実行する（ほかの手順には影響しない）"

step "dotfiles リポジトリの pre-commit フック（公開リポジトリなので秘密情報の検査を有効にする）"
git -C "$DOTFILES" config core.hooksPath .githooks
echo "core.hooksPath = .githooks"

step "設定ファイルのリンク（ぶつかる既存ファイルは ~/.dotfiles-backup/ へ退避）"
"$DOTFILES/scripts/link.sh"
# herdr のタブ番号を付け直すプラグインを登録する（登録先は ~/.config/herdr/plugins.json）
if command -v herdr >/dev/null 2>&1; then
  "$HOME/.config/herdr/sound.zsh" init && echo "herdr: 効果音のリンク"
  herdr plugin link "$HOME/.config/herdr/plugins/tab-numbers" >/dev/null && echo "herdr: プラグイン tab-numbers を登録"
  # ⌘U で Claude の利用上限を出すプラグイン
  herdr plugin link "$HOME/.config/herdr/plugins/usage" >/dev/null && echo "herdr: プラグイン usage を登録"
  # localhost のリンクを、その画面がある機械の open で開くプラグイン
  herdr plugin link "$HOME/.config/herdr/plugins/links" >/dev/null && echo "herdr: プラグイン links を登録"
fi
# lopen の受け取り役（ssh 先のファイルを手元の Preview で開く）を、ログイン中ずっと動かす
# （lopen-receiver を入れないマシン = packages.local で外したマシンでは何もしない）
if [ -e "$HOME/Library/LaunchAgents/dotfiles.lopen-receiver.plist" ]; then
  launchctl print "gui/$(id -u)/dotfiles.lopen-receiver" >/dev/null 2>&1 ||
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/dotfiles.lopen-receiver.plist"
fi
# 背景の絵を毎時 00 分と 30 分に替える
if [ -e "$HOME/Library/LaunchAgents/dotfiles.term-bg.plist" ]; then
  launchctl print "gui/$(id -u)/dotfiles.term-bg" >/dev/null 2>&1 ||
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/dotfiles.term-bg.plist"
  "$HOME/.local/bin/term-bg" next || echo "背景の絵を取れなかった。あとで term-bg next を実行する"
fi
# git config --global の書き込み先（その Mac だけの設定の置き場）。共通設定は ~/.config/git/config
[ -e "$HOME/.gitconfig" ] || : >"$HOME/.gitconfig"

step "GitHub CLI"
if ! gh auth status >/dev/null 2>&1; then
  gh auth login
fi
gh auth setup-git
gh alias set co 'pr checkout' --clobber >/dev/null
echo "gh: ログイン済み・git の認証ヘルパー設定済み・alias co"

step "Claude Code / Codex（公式インストーラー。~/.local/bin に入る）"
command -v claude >/dev/null 2>&1 || curl -fsSL https://claude.ai/install.sh | bash
command -v codex >/dev/null 2>&1 || curl -fsSL https://chatgpt.com/codex/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"

step "herdr と Claude Code の連携（再起動後に会話を再開するフック・herdr を操作するスキル）"
# フックは ~/.claude/settings.json に SessionStart のフックを足し、~/.claude/hooks/herdr-agent-state.sh を置く。
# スキルは使っている herdr と同じ版の説明書（herdr --skill）。herdr が書くものなので dotfiles には入れず、ここで入れる
mkdir -p "$HOME/.claude/skills/herdr"
herdr integration install claude
herdr --skill >"$HOME/.claude/skills/herdr/SKILL.md"

step "Claude Code の設定（守りと 5 つの skill は project-template の harness、残りは dotfiles の claude パッケージ）"
# CLAUDE.md・statusline・hooks・skills はリンク済み。settings.json はリンクにせず、両方が自分の分を書き足す（harness が先）
if [ -f "$HOME/project-template/harness/install.py" ]; then
  python3 "$HOME/project-template/harness/install.py"
else
  echo "project-template が無いので harness は入れない（入れるなら clone して setup.sh を流し直す）"
fi
python3 "$DOTFILES/scripts/claude-settings.py"

step "uv で入れるツール"
uv tool list 2>/dev/null | grep -q '^kaggle ' || uv tool install kaggle

step "アプリの設定（AltTab・Rectangle）"
python3 -I "$DOTFILES/scripts/macos-prefs.py" import

step "macOS の設定（スクロールの向き・Dock・Finder など。scripts/macos-defaults.sh）"
if ask "macOS の設定を入れますか？（Dock と Finder が再起動します）"; then
  "$DOTFILES/scripts/macos-defaults.sh"
fi

step "pmsetly（自作。メニューバーから pmset のスリープ無効化を切り替える）"
if [ -d /Applications/pmsetly.app ]; then
  echo "入っている"
elif ask "pmsetly を入れますか？（sudo で sudoers に pmset の 2 つのコマンドだけを追加します）"; then
  mkdir -p "$HOME/src"
  [ -d "$HOME/src/pmsetly" ] || gh repo clone TEIKOTA/pmsetly "$HOME/src/pmsetly"
  (cd "$HOME/src/pmsetly" && ./build.sh && sudo ./install.sh)
fi

step "brave-tab-switcher（自作。Brave のプレビュー付きタブ切り替え拡張）"
# Brave は手元のフォルダの拡張を自動では入れられないので、ここでは取ってくるだけ（読み込みは手作業）
if [ -d "$HOME/src/brave-tab-switcher" ]; then
  echo "取ってある: ~/src/brave-tab-switcher"
elif ask "brave-tab-switcher を ~/src に取ってきますか？"; then
  mkdir -p "$HOME/src"
  gh repo clone TEIKOTA/brave-tab-switcher "$HOME/src/brave-tab-switcher"
fi

step "点検"
"$DOTFILES/scripts/doctor.sh" || true

cat <<'EOF'

ここから先は手作業です（README.md の「手作業で行うこと」）:
  - App Store のアプリ（PowerPoint ほか）
  - 認証情報: SSH 鍵と ~/.ssh/config.local、rclone、各アプリへのログイン
  - Brave Sync を有効にし、同期されない設定を確かめる
  - brave-tab-switcher を Brave に読み込み、⌃Q / ⌃⇧Q を割り当てる
  - Raycast の設定の取り込み
  - 必要なら miniconda（研究用）
EOF
