#!/bin/zsh
# herdr の効果音を消す・戻す（⌘⇧M）。macOS の通知は消さない。
# config.toml の音は sound-now/ を指し、sound-now は sounds（鳴る）か muted（無音）へのリンク。
# リンクは dotfiles の外にあるので、切り替えても差分は出ない。
#   sound.zsh toggle   切り替えて、いまの状態を画面に出す
#   sound.zsh init     リンクが無ければ「鳴る」で作る（setup.sh から）
emulate -L zsh
dir=$HOME/.config/herdr now=$HOME/.config/herdr/sound-now
herdr=${HERDR_BIN_PATH:-herdr}
case $1 in
  init) [[ -L $now ]] || ln -s sounds $now ;;
  toggle)
    # 音が鳴るのは手元。ssh 先の画面で押すと ssh 先で動くので、切り替えずに知らせる
    if [[ -e $dir/tab-mark.local ]]; then
      $herdr notification show "効果音は手元のタブで切り替えてください" >/dev/null; exit 0
    fi
    if [[ $(readlink $now) == muted ]]; then
      ln -sfn sounds $now && $herdr notification show "効果音: あり" --sound done >/dev/null
    else
      ln -sfn muted $now && $herdr notification show "効果音: ミュート中" --body "⌘⇧M で戻す" >/dev/null
    fi ;;
  *) print -u2 "使い方: sound.zsh toggle|init"; exit 2 ;;
esac
