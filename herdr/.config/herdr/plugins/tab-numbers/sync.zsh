#!/bin/zsh -f
# タブの名前を「[並び順] 名前」にそろえる。
#   sync.zsh                    全ワークスペースの名前付きタブの番号を付け直す（herdr のプラグインのフックから）
#   sync.zsh TAB_ID NAME PREV   加えて TAB_ID のタブの名前を NAME にする（zsh の chpwd から）。
#                               いまの名前が番号だけ・前回自動で付けた PREV・NAME のどれかのときだけ変え、手で付けた名前は残す。
#                               自動で付けた名前（変えなかったときは PREV）を標準出力に出す。
# 番号だけのタブ（herdr の既定）は herdr が自分で詰め直すので触らない。
# 何度動かしても同じ結果になる（自分の rename で起きる tab.renamed でもう一度動いても何も変えずに終わる）。
emulate -L zsh
herdr=${HERDR_BIN_PATH:-herdr}
own=$1 name=$2 auto=$3
wslist=$($herdr workspace list 2>/dev/null) || { print -r -- $auto; exit 0 }
while [[ $wslist =~ '"workspace_id":"([^"]*)"' ]]; do
  ws=$match[1]; wslist=${wslist[$MEND+1,-1]}
  list=$($herdr tab list --workspace $ws 2>/dev/null) || continue
  pos=0
  while [[ $list =~ '"label":"([^"]*)",[^}]*"tab_id":"([^"]*)"' ]]; do
    label=$match[1]; id=$match[2]; list=${list[$MEND+1,-1]}; (( pos++ ))
    if [[ $label =~ '^\[[0-9]+\] (.*)$' ]]; then base=$match[1]; else base=$label; fi
    if [[ -n $own && $id == $own && ( $base == <-> || $base == "$auto" || $base == "$name" ) ]]; then
      base=$name; auto=$name
    fi
    [[ $base == <-> ]] && continue
    [[ $label == "[$pos] $base" ]] || $herdr tab rename $id "[$pos] $base" >/dev/null 2>&1
  done
done
print -r -- $auto
