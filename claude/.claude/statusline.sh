#!/bin/bash

# Claude Code status line
#
# 重要:
# - effortはstatus line入力JSONの.effort.levelだけを信頼する
# - ~/.claude/settings.jsonからeffortを取得しない
# - macOS標準のBash 3.2で動作する
#
# 5h / 7d の利用上限は herdr のサイドバーへ送る（下の「レートリミット」）。

input=$(cat)
NOW=$(date +%s)


# --- ANSIカラー ---
CYAN='\033[36m'
YELLOW='\033[33m'
RED='\033[31m'
GREEN='\033[32m'
MAGENTA='\033[35m'
DIM='\033[2m'
RESET='\033[0m'

# --- デフォルト値 ---
MODEL="Unknown"
EFFORT=""
SESSION_ID=""
SESSION_NAME=""

CTX_SIZE=200000
CTX_USED_PCT=""
CTX_INPUT=0
CTX_CACHE_CREATE=0
CTX_CACHE_READ=0
CTX_HAS_USAGE=0

CWD="."
LINES_ADD=0
LINES_DEL=0

FIVE_PCT=""
FIVE_RESET_EPOCH=0
SEVEN_PCT=""
SEVEN_RESET_EPOCH=0

# --- ユーティリティ関数 ---

is_int() {
  [[ "${1:-}" =~ ^-?[0-9]+$ ]]
}

to_nonneg_int() {
  local v="${1:-0}"

  if ! is_int "$v"; then
    printf '0'
    return
  fi

  if [ "$v" -lt 0 ]; then
    printf '0'
  else
    printf '%s' "$v"
  fi
}

normalize_pct() {
  local pct="${1:-}"

  if ! is_int "$pct"; then
    return
  fi

  [ "$pct" -lt 0 ] && pct=0
  [ "$pct" -gt 100 ] && pct=100

  printf '%s' "$pct"
}

color_for_pct() {
  local pct="${1:-0}"

  if ! is_int "$pct"; then
    pct=0
  fi

  [ "$pct" -lt 0 ] && pct=0
  [ "$pct" -gt 100 ] && pct=100

  local bucket=$(( (pct / 5) * 5 ))
  local color

  case "$bucket" in
    0|5)     color=108 ;;
    10|15)   color=107 ;;
    20|25)   color=142 ;;
    30|35)   color=143 ;;
    40|45)   color=179 ;;

    50|55)   color=178 ;;
    60|65)   color=172 ;;

    70|75)   color=166 ;;
    80|85)   color=130 ;;

    90|95)   color=124 ;;
    100)     color=88  ;;

    *)       color=108 ;;
  esac

  printf '\033[38;5;%sm' "$color"
}

progress_bar() {
  local pct="${1:-}"

  if ! is_int "$pct"; then
    pct=0
  fi

  [ "$pct" -lt 0 ] && pct=0
  [ "$pct" -gt 100 ] && pct=100

  # 20マス。約5%刻み。
  local filled=$(( (pct + 2) / 5 ))

  [ "$filled" -gt 20 ] && filled=20
  [ "$filled" -lt 0 ] && filled=0

  local i

  for ((i = 1; i <= 20; i++)); do
    if [ "$i" -le "$filled" ]; then
      printf '█'
    else
      printf '░'
    fi
  done
}

bar_line() {
  local label="$1"
  local pct="${2:-}"
  local reset_str="${3:-}"

  if is_int "$pct"; then
    pct=$(normalize_pct "$pct")

    printf '%b%s %s %3s%%%b%s' \
      "$(color_for_pct "$pct")" \
      "$label" \
      "$(progress_bar "$pct")" \
      "$pct" \
      "$RESET" \
      "$reset_str"
  else
    printf '%b%s ░░░░░░░░░░░░░░░░░░░░  --%%%b%s' \
      "$DIM" \
      "$label" \
      "$RESET" \
      "$reset_str"
  fi
}

format_reset() {
  local epoch="${1:-}"

  if [ -z "$epoch" ] ||
     [ "$epoch" = "0" ] ||
     [ "$epoch" = "null" ]; then
    return
  fi

  if ! is_int "$epoch"; then
    return
  fi

  # ミリ秒epochなら秒へ変換
  if [ "$epoch" -gt 9999999999 ]; then
    epoch=$(( epoch / 1000 ))
  fi

  local rem=$(( epoch - NOW ))

  [ "$rem" -le 0 ] && return

  local d=$(( rem / 86400 ))
  local h=$(( rem % 86400 / 3600 ))
  local m=$(( rem % 3600 / 60 ))

  if [ "$d" -gt 0 ]; then
    printf ' %d日 %2d時間 %2d分' "$d" "$h" "$m"
  elif [ "$h" -gt 0 ]; then
    printf '     %2d時間 %2d分' "$h" "$m"
  else
    printf '            %2d分' "$m"
  fi
}

# --- stdin JSONパース ---

if command -v jq >/dev/null 2>&1; then
  parsed="$(
    printf '%s' "$input" | jq -r '
      def num_or_null(x):
        if x == null then
          null
        elif (x | type) == "number" then
          x
        elif (x | type) == "string" then
          try (x | tonumber) catch null
        else
          null
        end;

      def int_string(x; default):
        (num_or_null(x)) as $n
        | if $n == null then
            (default | tostring)
          else
            ($n | floor | tostring)
          end;

      def pct_string(x):
        (num_or_null(x)) as $n
        | if $n == null then
            ""
          else
            (
              if $n < 0 then
                0
              elif $n > 100 then
                100
              else
                $n
              end
              | floor
              | tostring
            )
          end;

      try (
        "MODEL=" +
          (
            (.model.display_name // "Unknown")
            | tostring
            | @sh
          ),

        # セッション固有のライブeffort。
        "EFFORT=" +
          (
            (.effort.level // "")
            | tostring
            | @sh
          ),

        "SESSION_ID=" +
          (
            (.session_id // "")
            | tostring
            | @sh
          ),

        "SESSION_NAME=" +
          (
            (.session_name // "")
            | tostring
            | @sh
          ),

        "CTX_SIZE=" +
          int_string(
            .context_window.context_window_size;
            200000
          ),

        "CTX_USED_PCT=" +
          pct_string(
            .context_window.used_percentage
          ),

        "CTX_HAS_USAGE=" +
          (
            if (
              (.context_window.current_usage? | type)
              == "object"
            ) then
              "1"
            else
              "0"
            end
          ),

        "CTX_INPUT=" +
          int_string(
            .context_window.current_usage.input_tokens;
            0
          ),

        "CTX_CACHE_CREATE=" +
          int_string(
            .context_window.current_usage.cache_creation_input_tokens;
            0
          ),

        "CTX_CACHE_READ=" +
          int_string(
            .context_window.current_usage.cache_read_input_tokens;
            0
          ),

        "CWD=" +
          (
            (
              .workspace.current_dir
              // .cwd
              // "."
            )
            | tostring
            | @sh
          ),

        "LINES_ADD=" +
          int_string(
            .cost.total_lines_added;
            0
          ),

        "LINES_DEL=" +
          int_string(
            .cost.total_lines_removed;
            0
          ),

        "FIVE_PCT=" +
          pct_string(
            .rate_limits.five_hour.used_percentage
          ),

        "FIVE_RESET_EPOCH=" +
          int_string(
            .rate_limits.five_hour.resets_at;
            0
          ),

        "SEVEN_PCT=" +
          pct_string(
            .rate_limits.seven_day.used_percentage
          ),

        "SEVEN_RESET_EPOCH=" +
          int_string(
            .rate_limits.seven_day.resets_at;
            0
          )
      ) catch empty
    ' 2>/dev/null
  )"

  if [ -n "$parsed" ]; then
    eval "$parsed"
  fi
fi

# --- 数値の最終防衛 ---

CTX_SIZE=$(to_nonneg_int "$CTX_SIZE")
CTX_INPUT=$(to_nonneg_int "$CTX_INPUT")
CTX_CACHE_CREATE=$(to_nonneg_int "$CTX_CACHE_CREATE")
CTX_CACHE_READ=$(to_nonneg_int "$CTX_CACHE_READ")
LINES_ADD=$(to_nonneg_int "$LINES_ADD")
LINES_DEL=$(to_nonneg_int "$LINES_DEL")

if [ "$CTX_SIZE" -le 0 ]; then
  CTX_SIZE=200000
fi

# --- Context使用率 ---

CTX_PCT=""

# 公式のused_percentageを優先する。
if is_int "$CTX_USED_PCT"; then
  CTX_PCT=$(normalize_pct "$CTX_USED_PCT")

# used_percentageがない場合だけ、入力tokenから再計算する。
elif [ "$CTX_HAS_USAGE" = "1" ]; then
  CTX_TOTAL=$(
    (
      CTX_INPUT
      + CTX_CACHE_CREATE
      + CTX_CACHE_READ
    )
  )

  CTX_PCT=$(( CTX_TOTAL * 100 / CTX_SIZE ))
  CTX_PCT=$(normalize_pct "$CTX_PCT")
fi

# --- auto-compact guard 連携(表示は変えない) ---
# PreCompact hook (guard-auto-compact.sh) が読む使用率をセッション別に書き出す。
# 85%以上なら dirty でも緊急 compact を許可するための入力。
if [ -n "$SESSION_ID" ] && is_int "$CTX_PCT"; then
  mkdir -p "$HOME/.claude/tmp" 2>/dev/null \
    && printf '%s' "$CTX_PCT" > "$HOME/.claude/tmp/compact-pct-$SESSION_ID" 2>/dev/null || true
fi

# --- Effort ---

# 正式なライブ値だけを採用する。
# settings.jsonへのフォールバックは禁止。
case "$EFFORT" in
  low|medium|high|xhigh|max)
    ;;
  *)
    EFFORT=""
    ;;
esac

EFFORT_LABEL=""

if [ -n "$EFFORT" ]; then
  EFFORT_LABEL=" ${YELLOW}${EFFORT}${RESET}"
fi

# --- セッション名 ---
# /rename で付けた名前、なければ自動で付いたタイトル（「実験のスライド役」など）。どちらもなければ出さない。

SESSION_LABEL=""

if [ -n "$SESSION_NAME" ]; then
  SESSION_LABEL=" | ${SESSION_NAME}"
fi

# --- Gitブランチ ---

GIT_BRANCH=""

if [ -n "$CWD" ] &&
   git -C "$CWD" rev-parse --git-dir >/dev/null 2>&1; then

  BRANCH=$(
    git \
      -C "$CWD" \
      --no-optional-locks \
      branch \
      --show-current \
      2>/dev/null
  )

  if [ -n "$BRANCH" ]; then
    GIT_BRANCH=" | ${MAGENTA}${BRANCH}${RESET}"
  fi
fi

# --- レートリミット ---
# 5h と 7d は herdr の中では出さない（⌘U で画面の中央に出す。下の「押したときだけ見るための値」）。
# herdr の外で動いているときだけ、1 行目の末尾に短く付ける。

short_remain() {
  local epoch="${1:-0}"
  is_int "$epoch" || return
  [ "$epoch" -gt 9999999999 ] && epoch=$(( epoch / 1000 ))
  local rem=$(( epoch - NOW ))
  [ "$rem" -le 0 ] && return
  local d=$(( rem / 86400 )) h=$(( rem % 86400 / 3600 )) m=$(( rem % 3600 / 60 ))
  if [ "$d" -gt 0 ]; then printf '%dd%dh' "$d" "$h"
  elif [ "$h" -gt 0 ]; then printf '%dh%02dm' "$h" "$m"
  else printf '%dm' "$m"; fi
}

limit_part() {
  local label="$1" pct="$2" epoch="$3"
  is_int "$pct" || { printf '%s --%%' "$label"; return; }
  local r; r=$(short_remain "$epoch")
  printf '%s %s%%%s' "$label" "$pct" "${r:+ $r}"
}

FIVE_TEXT=""; SEVEN_TEXT=""; LIMITS_TEXT=""
if is_int "$FIVE_PCT" || is_int "$SEVEN_PCT"; then
  FIVE_TEXT="$(limit_part 5h "$FIVE_PCT" "$FIVE_RESET_EPOCH")"
  SEVEN_TEXT="$(limit_part 7d "$SEVEN_PCT" "$SEVEN_RESET_EPOCH")"
  LIMITS_TEXT="$FIVE_TEXT · $SEVEN_TEXT"
fi

# 押したときだけ見るための値を残す（herdr のプラグイン dotfiles.usage が ⌘U で画面の中央に出す）。
# 形: 「5h の % 5h のリセット時刻 7d の % 7d のリセット時刻 取れた時刻」（% が無いときは -）
# 手元のファイルに書き、herdr の中なら workspace の表示用の値 $limits にも送る（ssh 先の値を手元から読むため）。
# 同じ値を何度も送らない。値が変わったとき、または 5 分たったときだけ送る。
HERDR_CMD="${HERDR_BIN_PATH:-$(command -v herdr 2>/dev/null)}"
if is_int "$FIVE_PCT" || is_int "$SEVEN_PCT"; then
  RAW_KEY="${FIVE_PCT:--} ${FIVE_RESET_EPOCH:-0} ${SEVEN_PCT:--} ${SEVEN_RESET_EPOCH:-0}"
  cache="$HOME/.claude/tmp/claude-limits"
  last="$(cat "$cache" 2>/dev/null)"
  last_at="${last##* }"
  age=999
  is_int "$last_at" && age=$(( NOW - last_at ))
  if [ "${last% *}" != "$RAW_KEY" ] || [ "$age" -ge 300 ]; then
    mkdir -p "$HOME/.claude/tmp" 2>/dev/null
    printf '%s %s' "$RAW_KEY" "$NOW" > "$cache" 2>/dev/null
    if [ -n "$HERDR_WORKSPACE_ID" ] && [ -x "$HERDR_CMD" ]; then
      ( "$HERDR_CMD" workspace report-metadata "$HERDR_WORKSPACE_ID" \
          --source claude-statusline --token "limits=$RAW_KEY $NOW" \
          --clear-token limits_5h --clear-token limits_7d \
          --ttl-ms 86400000 >/dev/null 2>&1 & )
    fi
  fi
fi

# herdr の外では、1 行目の末尾に短く付ける
LIMITS_INLINE=""
if [ -z "$HERDR_WORKSPACE_ID" ] && [ -n "$LIMITS_TEXT" ]; then
  LIMITS_INLINE=" | ${DIM}${LIMITS_TEXT}${RESET}"
fi

# --- 出力 ---
# 1 行だけ: 文脈の使用率 | モデル effort | ブランチ | セッション名

printf '%b' \
  "$(bar_line "cx" "$CTX_PCT") | ${CYAN}${MODEL}${RESET}${EFFORT_LABEL}${GIT_BRANCH}${SESSION_LABEL}${LIMITS_INLINE}"
