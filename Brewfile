# 共通の Brewfile（2026-12-05 にグループごとに選び直したもの。経緯は docs/DESIGN.md）
# 選ぶ前の全量（brew bundle dump）は公開せず、手元のバックアップにだけ残した
# 端末ごとの追加分は Brewfile.local に書く（gitignore 済み）

tap "laishulu/homebrew"
tap "supabase/tap"

# --- G1 中核 ---
brew "neovim"
brew "gh"
brew "lazygit"
brew "ripgrep"
brew "fd"
brew "fzf"
brew "tree-sitter-cli"
brew "laishulu/homebrew/macism"   # nvim: 挿入モードを抜けたら英数へ
brew "tree"
brew "mosh"
brew "zoxide"
brew "stow"
brew "bash"
brew "herdr"                      # Ghostty + herdr（cmux の代わり）
brew "gitleaks"                   # dotfiles の pre-commit で秘密情報を検出

# --- G2 言語 ---
brew "uv"
brew "node"
brew "pnpm"

# --- G3 文書 ---
brew "qpdf"
brew "poppler"
cask "mactex"
cask "mathpix-snipping-tool"

# --- G4 メディア ---
brew "vhs"
brew "whisper-cpp"
brew "yt-dlp"

# --- G5 iOS ---
brew "xcodegen"
brew "asc"
brew "libimobiledevice"

# --- G6 クラウド ---
brew "rclone"
brew "supabase/tap/supabase"
brew "cloudflared"
cask "orbstack"
# 遠隔で使う Mac は、ログイン前からつながる tailscaled を使う（docs/DESIGN.md）。アプリ版と両方は入れない
if File.exist?("/Library/LaunchDaemons/com.tailscale.tailscaled.plist")
  brew "tailscale"
else
  cask "tailscale-app"
end

# --- G7 AI・開発補助 ---
brew "rtk"
npm "@earendil-works/pi-coding-agent"
# claude / codex は setup.sh で公式インストーラーから入れる

# --- G8 アプリ ---
cask "ghostty"
cask "font-jetbrains-mono"
cask "font-udev-gothic"  # Ghostty の文字（JetBrains Mono + BIZ UDゴシック）
cask "font-noto-sans-jp"  # 資料（スライド・図・文書）の基本の文字。可変フォント版だけなので、太さ別のファイルは scripts/fonts.sh で入れる
cask "alt-tab"
cask "karabiner-elements"
cask "rectangle"
cask "raycast"
cask "brave-browser"
cask "chatgpt"
cask "claude"  # Claude のデスクトップアプリ（Claude Code は setup.sh が公式インストーラーで入れる）
cask "spotify"
cask "minecraft"
