# popup の中身: 5h と 7d をステータスラインと同じ色付きゲージで出し、何かキーを押すと閉じる。
# 開いている間は 20 秒ごとに読み直す。
# 値の形（statusline.sh が書く 1 行）: 「5h の % 5h のリセット時刻 7d の % 7d のリセット時刻 取れた時刻」（% が無いときは -）
herdr="${HERDR_BIN_PATH:-herdr}"
jq=/usr/bin/jq; [[ -x $jq ]] || jq=jq
local_file="$HOME/.claude/tmp/claude-limits"

# いちばん新しい値を探す。出力: 「値の 1 行<TAB>どこから」
newest() {
  local best="" from="" line at best_at=0 label
  if [[ -r $local_file ]]; then
    line="$(<$local_file)"; at="${line##* }"
    [[ $at == <-> ]] && (( at > best_at )) && { best=$line; best_at=$at; from="手元"; }
  fi
  for label in ${(f)"$("$herdr" machine list --json 2>/dev/null | $jq -r '(.[]? // .machines[]?) | select(.enabled) | .label' 2>/dev/null)"}; do
    for line in ${(f)"$("$herdr" --machine "$label" workspace list 2>/dev/null | $jq -r '.. | objects | select(has("tokens")) | .tokens.limits // empty' 2>/dev/null)"}; do
      at="${line##* }"
      [[ $at == <-> ]] && (( at > best_at )) && { best=$line; best_at=$at; from="${label%%/*}"; }
    done
  done
  print -- "$best"$'\t'"$from"
}

color() {  # 使用率に応じた色（statusline.sh と同じ段階）
  local b=$(( ($1 / 5) * 5 )) c
  case $b in
    0|5) c=108;; 10|15) c=107;; 20|25) c=142;; 30|35) c=143;; 40|45) c=179;;
    50|55) c=178;; 60|65) c=172;; 70|75) c=166;; 80|85) c=130;; 90|95) c=124;; *) c=88;;
  esac
  print -n "\e[38;5;${c}m"
}

remain() {  # リセットまでの時間
  local rem=$(( $1 - EPOCHSECONDS ))
  (( rem <= 0 )) && { print -n "リセット済み"; return; }
  local d=$(( rem / 86400 )) h=$(( rem % 86400 / 3600 )) m=$(( rem % 3600 / 60 ))
  if (( d > 0 )); then print -n "${d}日 ${h}時間後にリセット"
  elif (( h > 0 )); then print -n "${h}時間 ${m}分後にリセット"
  else print -n "${m}分後にリセット"; fi
}

bar() {  # 「5h ██████░░░░  29%   1時間 03分後にリセット」
  local label=$1 pct=$2 reset=$3 i filled out=""
  if [[ $pct != <-> ]]; then
    print -- " \e[2m$label ░░░░░░░░░░░░░░░░░░░░   --%\e[0m"; return
  fi
  filled=$(( (pct + 2) / 5 )); (( filled > 20 )) && filled=20
  for (( i = 1; i <= 20; i++ )); do (( i <= filled )) && out+="█" || out+="░"; done
  print -- " $(color $pct)$label $out $(printf '%3d' $pct)%\e[0m   $(remain $reset)"
}

zmodload zsh/datetime
[[ -t 0 ]] || exit 1  # 画面につながっていないとき（試しに流したときなど）は回り続けないよう抜ける
print -n "\e[?25l"  # カーソルを隠す
trap 'print -n "\e[?25h"' EXIT
while true; do
  result="$(newest)"; line="${result%%$'\t'*}"; from="${result#*$'\t'}"
  print -n "\e[H\e[2J"
  print -- ""
  if [[ -z $line ]]; then
    print -- " Claude の利用上限: まだ値がありません"
    print -- " \e[2m（Claude Code が一度応答すると、ステータスラインが値を残します）\e[0m"
  else
    parts=(${=line})
    age=$(( EPOCHSECONDS - parts[5] ))
    if (( age < 60 )); then ago="${age}秒前"; elif (( age < 3600 )); then ago="$(( age / 60 ))分前"; else ago="$(( age / 3600 ))時間前"; fi
    print -- " Claude の利用上限   \e[2m${from}で ${ago}に取得\e[0m"
    print -- ""
    bar 5h $parts[1] $parts[2]
    bar 7d $parts[3] $parts[4]
  fi
  print -- ""
  print -- " \e[2m何かキーを押すと閉じる\e[0m"
  read -s -k 1 -t 20 && break
  [[ -t 0 ]] || break
done
