#!/bin/zsh -f
# タブを選んだら、そのタブを先頭へ動かす（タブの並び = 使った順）。
#   mru.zsh                tab.focused のイベントから（選んだタブは HERDR_PLUGIN_EVENT_JSON）
#   mru.zsh TAB_ID WS_ID   cycle.zsh の確定から
# ⌃Tab でたどっている間（cycle.zsh の印がある間）は動かさない。すでに先頭なら何もしない。
# 動かすと tab.moved が出て sync.zsh が番号を付け直す。タブを動かす CLI は無いので、API（tab.move）をソケットへ送る。
emulate -L zsh
herdr=${HERDR_BIN_PATH:-herdr}
sock=${HERDR_SOCKET_PATH:-$HOME/.config/herdr/herdr.sock}
cycling=$HERDR_PLUGIN_STATE_DIR/cycle
if (( $# == 2 )); then
  id=$1 ws=$2
else
  [[ -f $cycling ]] && exit 0
  [[ $HERDR_PLUGIN_EVENT_JSON =~ '"tab_id":"([^"]*)"' ]] || exit 0; id=$match[1]
  [[ $HERDR_PLUGIN_EVENT_JSON =~ '"workspace_id":"([^"]*)"' ]] || exit 0; ws=$match[1]
fi
list=$($herdr tab list --workspace $ws 2>/dev/null) || exit 0
[[ $list =~ '"tab_id":"([^"]*)"' && $match[1] == $id ]] && exit 0
print -r -- "{\"id\":\"mru\",\"method\":\"tab.move\",\"params\":{\"tab_id\":\"$id\",\"insert_index\":0}}" | nc -U -w 2 $sock >/dev/null
