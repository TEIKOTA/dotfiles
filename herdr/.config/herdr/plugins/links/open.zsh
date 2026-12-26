#!/bin/zsh -f
# herdr が渡すクリックの内容（JSON）から URL を取り出して開く
url=$(print -r -- "$HERDR_PLUGIN_CONTEXT_JSON" | /usr/bin/plutil -extract clicked_url raw -o - -) || exit 1
[[ $url == http(s|)://* ]] || exit 1
export HERDR_ENV=1
if [[ -x ~/.local/bin/open ]]; then exec ~/.local/bin/open "$url"; else exec /usr/bin/open "$url"; fi
