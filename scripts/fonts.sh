#!/bin/bash
# Noto Sans JP（資料の基本の文字）の太さ別のファイルを ~/Library/Fonts に入れる。setup.sh から呼ぶ。単独でも実行できる。
#
# brew の font-noto-sans-jp は、太さを変えられる可変フォント 1 ファイルだけ（既定の太さが一番細い Thin）。matplotlib は
# 可変フォントの太さを選べず極細で描くので、太さ別のファイルも要る。両方あれば matplotlib は Regular / Bold を選ぶ。
# 入手先は Google Fonts の公式の配布先（https://fonts.google.com/download/list?family=Noto%20Sans%20JP に載っている URL）。
# 版（v57）とハッシュを固定している。すでにあるファイルは、版が違っても触らない。
set -euo pipefail

BASE=https://fonts.gstatic.com/s/notosansjp/v57
DEST="$HOME/Library/Fonts"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$DEST"

added=0
while read -r name sha file; do
  [ -e "$DEST/$name" ] && continue
  curl -fsSL --retry 2 --max-time 120 -o "$tmp/$name" "$BASE/$file" </dev/null
  if [ "$(shasum -a 256 "$tmp/$name" | cut -d' ' -f1)" != "$sha" ]; then
    echo "$name: ハッシュが合わないので入れない" >&2
    exit 1
  fi
  mv "$tmp/$name" "$DEST/$name"
  added=$((added + 1))
done <<'LIST'
NotoSansJP-Thin.ttf aad0a5194366fece00859d83385e9d374a1e968f2d452b264cb4ad35b14261d6 -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFBEi75vY0rw-oME.ttf
NotoSansJP-ExtraLight.ttf 648c806ffaf31057d1e03f9e0e086264ad1f270367737d689783d5c601191193 -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFJEj75vY0rw-oME.ttf
NotoSansJP-Light.ttf c0e4ebff62a7b659cf70bf4aa66a4fefc46d88d6b4c4b4698b764aa383bf66f3 -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFE8j75vY0rw-oME.ttf
NotoSansJP-Regular.ttf 6255ea4692e97ef27330304fb96fd650f9111f868cd585fcf2802d42823930e5 -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFBEj75vY0rw-oME.ttf
NotoSansJP-Medium.ttf b8a0f28c584094ff2f803d75ce20ae473aa271b8e3bc3ea7a06b1241c85c8477 -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFCMj75vY0rw-oME.ttf
NotoSansJP-SemiBold.ttf 92eff4421bb0b7c6f4c02a5d2dcec3bd13d3a1251a36e459b8077fe9ef90ee6f -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFM8k75vY0rw-oME.ttf
NotoSansJP-Bold.ttf 7c03e14d8a03e8f5181dbd130712d51e4ae01ac648cbd59442ae8b16c0951835 -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFPYk75vY0rw-oME.ttf
NotoSansJP-ExtraBold.ttf 30bda59cd7230e324566ec48683ed180f98ad44ddf7d027c366ec5d2e9d67d7d -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFJEk75vY0rw-oME.ttf
NotoSansJP-Black.ttf ae5d8a1f62260ea23acb39e4c330ba3b2866edf61206aa70a67d057c791f25ba -F6jfjtqLzI2JPCgQBnw7HFyzSD-AsregP8VFLgk75vY0rw-oME.ttf
LIST
echo "Noto Sans JP の太さ別のファイル: $added 個入れた（ほかは入っている）"
