#!/bin/zsh -l
# いま見ているペインのプロジェクトで、最後に更新された Markdown を、herdr の新しいタブの nvim で開く（⌘G）。
# nvim を閉じるとタブも閉じる。ssh 先の画面を見ているときは、ssh 先のファイルを開く。
# プロジェクト = git のリポジトリ（git の外ならそのフォルダ。広すぎる所を探さないよう、4 階層まで）
# OPEN_MD_BACKGROUND=1 なら、画面を切り替えずに裏で開く（動作の確認用）
emulate -L zsh
herdr=${HERDR_BIN_PATH:-herdr}
cd -q -- "${HERDR_ACTIVE_PANE_CWD:-$PWD}" || exit 1
if root=$(git rev-parse --show-toplevel 2>/dev/null); then depth=(); else root=$PWD; depth=(--max-depth 4); fi
# git が無視するフォルダのメモも拾う（-I）。部品のフォルダだけ除く
latest=$(fd -HI -t f -e md $depth -E .git -E node_modules -E .venv -E Library . $root -0 2>/dev/null \
  | xargs -0 stat -f '%m %N' 2>/dev/null | sort -rn | head -1)
file=${latest#* }
[[ -n $file ]] || { $herdr notification show "Markdown がありません" --body "$root" >/dev/null; exit 0 }
[[ -n $OPEN_MD_BACKGROUND ]] && focus=--no-focus || focus=--focus
made=$($herdr tab create --cwd "${file:h}" --label "${file:t}" $focus) || exit 1
[[ $made =~ '"pane_id":"([^"]+)"' ]] || exit 1
$herdr pane run $match[1] "exec nvim -- ${(q)file}" >/dev/null
