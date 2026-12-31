# stow パッケージの一覧（setup.sh・scripts/link.sh・scripts/doctor.sh が読み込む）
# 並びは、壊れても影響の小さい順（移行もこの順に 1 つずつ行う）

PACKAGES="ghostty term-bg herdr lopen lopen-receiver latex conda lazygit git ssh karabiner nvim zsh claude rtk"
# マシンごとに入れるパッケージを変えるときは、~/dotfiles/packages.local で PACKAGES を上書きする（gitignore 済み。
# 例は examples/packages.local.example）。setup.sh・link.sh・doctor.sh がこれに従う
[ -f "$DOTFILES/packages.local" ] && . "$DOTFILES/packages.local"

# ディレクトリごとリンクするパッケージ（アプリが中のファイルを作ったり書き換えたりするため）
#   nvim:      lazy.nvim が lazy-lock.json を書き換える
#   karabiner: Karabiner-Elements が karabiner.json を書き換え、自動バックアップも作る
#              （公式ドキュメントもファイルではなくディレクトリのリンクを勧めている）
fold_dir() {
  case "$1" in
    nvim) echo ".config/nvim" ;;
    karabiner) echo ".config/karabiner" ;;
    *) echo "" ;;
  esac
}
