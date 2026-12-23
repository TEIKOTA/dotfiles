#!/bin/zsh -f
# ⌃Tab で「使った順」をたどる。
#   cycle.zsh next|prev   たどり始めなら使った順（mru.zsh の記録）を写し、その中で次・前のタブへ移る
#   cycle.zsh commit      ⌃ を離したとき。たどっていたら印を消し、今のタブを「最後に使ったタブ」にする（mru.zsh）
# タブの並びは動かさない。
# 印（$HERDR_PLUGIN_STATE_DIR/cycle）: 1 行目 = ワークスペース、2 行目 = 今の位置、3 行目以降 = 覚えた並び。
# ⌃ を離した合図が届かなかったときのため、30 秒より古い印は捨てて最初からにする。
emulate -L zsh
zmodload zsh/stat zsh/datetime
herdr=${HERDR_BIN_PATH:-herdr}
dir=${HERDR_PLUGIN_STATE_DIR:?}; mkdir -p $dir
state=$dir/cycle
[[ $HERDR_PLUGIN_CONTEXT_JSON =~ '"workspace_id":"([^"]*)"' ]] || exit 0; ws=$match[1]
[[ $HERDR_PLUGIN_CONTEXT_JSON =~ '"tab_id":"([^"]*)"' ]] || exit 0; cur=$match[1]

if [[ -f $state ]] && (( EPOCHSECONDS - $(zstat +mtime $state) > 30 )); then rm -f $state; fi

if [[ $1 == commit ]]; then
  [[ -f $state ]] || exit 0
  rm -f $state
  exec zsh -f ${0:h}/mru.zsh $cur $ws
fi

if [[ -f $state ]]; then
  lines=("${(@f)$(<$state)}")
  [[ $lines[1] == $ws ]] || { rm -f $state; lines=() }
fi
if [[ ! -f $state ]]; then
  list=$($herdr tab list --workspace $ws 2>/dev/null) || exit 0
  open=()
  while [[ $list =~ '"tab_id":"([^"]*)"' ]]; do open+=$match[1]; list=${list[$MEND+1,-1]}; done
  used=(); [[ -f $dir/order-$ws ]] && used=("${(@f)$(<$dir/order-$ws)}")
  # 今のタブ → 使った順（閉じたものは除く）→ まだ使った記録の無いもの
  tabs=($cur ${${used:*open}:#$cur}); tabs+=(${${open:|used}:#$cur})
  pos=1
else
  pos=$lines[2]; tabs=(${lines[3,-1]})
fi
(( $#tabs < 2 )) && exit 0
if [[ $1 == prev ]]; then (( pos = (pos - 2 + $#tabs) % $#tabs + 1 )); else (( pos = pos % $#tabs + 1 )); fi
print -l -- $ws $pos $tabs > $state
$herdr tab focus $tabs[pos] >/dev/null 2>&1
