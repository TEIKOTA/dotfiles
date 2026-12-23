#!/bin/zsh -f
# タブを使った順を覚える（⌃Tab の cycle.zsh が使う）。タブの並びそのものは動かさない。
#   mru.zsh                tab.focused のイベントから（選んだタブは HERDR_PLUGIN_EVENT_JSON）
#   mru.zsh TAB_ID WS_ID   cycle.zsh の確定から
# ⌃Tab でたどっている間（cycle.zsh の印がある間）は記録しない。
# 記録: $HERDR_PLUGIN_STATE_DIR/order-<ワークスペース>。1 行に 1 つ、新しく使った順のタブの ID。
emulate -L zsh
dir=${HERDR_PLUGIN_STATE_DIR:?}; mkdir -p $dir
if (( $# == 2 )); then
  id=$1 ws=$2
else
  [[ -f $dir/cycle ]] && exit 0
  [[ $HERDR_PLUGIN_EVENT_JSON =~ '"tab_id":"([^"]*)"' ]] || exit 0; id=$match[1]
  [[ $HERDR_PLUGIN_EVENT_JSON =~ '"workspace_id":"([^"]*)"' ]] || exit 0; ws=$match[1]
fi
order=$dir/order-$ws
old=(); [[ -f $order ]] && old=("${(@f)$(cat $order)}")
print -l -- $id ${old:#$id} > $order
