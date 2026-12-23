#!/bin/zsh -l
# ファイルを、Ghostty の中の herdr に新しいタブを作って nvim で開く。nvim を閉じるとタブも閉じる。
# Finder のダブルクリックから、scripts/nvim-app.sh が作る「Neovim で開く.app」が呼ぶ。
emulate -L zsh
(( $# )) || exit 0
# NVIM_OPEN_BACKGROUND=1 なら、画面を切り替えずに裏で開く（動作の確認用）
if [[ -n $NVIM_OPEN_BACKGROUND ]]; then focus=--no-focus; else focus=--focus; open -a Ghostty; fi
# Ghostty を起動したばかりなら、herdr が立ち上がるのを待つ（最大 10 秒）
for i in {1..50}; do herdr workspace list >/dev/null 2>&1 && break; sleep 0.2; done
made=$(herdr tab create --cwd "${1:h}" --label "${1:t}" $focus) || { print -u2 "herdr にタブを作れません"; exit 1 }
[[ $made =~ '"pane_id":"([^"]+)"' ]] || { print -u2 "herdr の返事を読めません: $made"; exit 1 }
herdr pane run $match[1] "exec nvim -- ${(j: :)${(@q)@}}" >/dev/null
