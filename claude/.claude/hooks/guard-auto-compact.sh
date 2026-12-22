#!/usr/bin/env bash
#
# PreCompact (matcher: "auto") guard.
#
# 「区切り」でだけ auto-compact を許可する。区切りは明示マーカーで判定する:
#   - session-scoped マーカー ~/.claude/tmp/compact-ok-<session_id> がある
#       -> 区切り(git commit 直後に mark-compact-ok-on-commit.sh が自動で書く)。
#          消費(削除)して許可
#   - プロジェクト直下に .compact-ok がある -> 区切り。消費して許可
#       (cwd → git toplevel → worktree の main repo root の順に探す。
#        worktree 作業や cd 持続で touch 位置がズレても拾えるようにする)
#   - どちらも無い                -> 実装中とみなしブロック
#   - 使用率 >= 85%               -> マーカー無しでも緊急許可(上限で失敗させない)
#
# 使用率による段階(2026-12-21〜。auto-compact のしきい値は settings の 30%):
#   30〜60%: プロジェクト直下の .compact-ok(Claude が「話題が切り替わり、前の細部はもう要らない」と
#            判断して置いたもの)だけで許可する。commit 由来の自動マーカーは使わず、消費もせず残す
#            (A→B→C→D と続く作業の途中の commit で要約されないように)。
#   60%〜  : commit 由来の自動マーカーでも許可する。
#
# 判断はすべて 1 行ずつ ~/.claude/tmp/compact-guard.log に残す(時刻・セッション・使用率・判断・理由)。
#
# マーカーは「置いた区切りでの許可」であり、立ち入り自由の許可証ではない。
# マーカーが消費されるのは *次に compact しきい値を跨いだ瞬間* なので、時間だけ
# を条件にすると「50% の区切りで置く → 次の作業で 60% に到達 → 作業の途中で
# 消費される」が起きる。これを防ぐため、有効性は使用率で判定する:
#
#   - スタンプ付きマーカー(中身に置いた時点の使用率)
#       現在の使用率 - スタンプ > MAX_PCT_DRIFT なら「置いた区切りから作業が
#       進んだ」とみなして失効。上限として MARKER_TTL_SECS も併用する。
#   - スタンプ無しマーカー(素の `touch .compact-ok` など。使用率が不明)
#       UNSTAMPED_TTL_SECS(短い)だけ有効。区切り時点で既にしきい値を超えて
#       いれば直ちに消費され、下回っていれば消費されずに失効する(失効しても
#       損はない。次の区切り・次の commit でまた付く)。
#
# スタンプは stamp-compact-ok-marker.sh(PostToolUse: Bash)が書く。
# 失効マーカーは掃除(削除)だけして不許可のまま進む。
#
# 使用率は statusline.sh が ~/.claude/tmp/compact-pct-<session_id> に書き出す。
# 手動 /compact は settings の matcher:"auto" でこのフックに来ない。
set -euo pipefail

# ガード自体が壊れている場合(jq 不在など)はブロックせず素通しにする
command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"

session_id="$(jq -r '.session_id // ""' <<<"$input" 2>/dev/null || echo "")"
cwd="$(jq -r '.cwd // ""' <<<"$input" 2>/dev/null || echo "")"

MARKER_TTL_SECS=$((6 * 3600))      # スタンプ付きマーカーの絶対上限
UNSTAMPED_TTL_SECS=$((15 * 60))    # 使用率スタンプが無いマーカーの有効期間
MAX_PCT_DRIFT=5                    # 置いた時点からの使用率の許容増分(ポイント)
NOW="$(date +%s)"
COMMIT_MARKER_MIN_PCT=60           # これ未満では commit 由来の自動マーカーを使わない
GUARD_LOG="${COMPACT_GUARD_LOG:-$HOME/.claude/tmp/compact-guard.log}"

# 判断を 1 行残す。引数: allow|block 理由
log_decision() {
  mkdir -p "$(dirname "$GUARD_LOG")" 2>/dev/null || true
  printf '%s\t%s\t%s%%\t%s\t%s\t%s\n' "$(date '+%Y-%m-%dT%H:%M:%S')" "${session_id:0:8}" "${cur_pct:-?}" "$1" "$2" "${cwd/#$HOME/~}" \
    >> "$GUARD_LOG" 2>/dev/null || true
}

# 古いファイルを掃除(compaction 時のみ実行なので低頻度)
find "$HOME/.claude/tmp" \( -name 'compact-pct-*' -o -name 'compact-ok-*' \) \
  -mtime +2 -delete 2>/dev/null || true

# --- 現在の使用率(取得できなければ空。空なら使用率による判定はしない) ---
cur_pct=""
pct_file="$HOME/.claude/tmp/compact-pct-$session_id"
if [ -n "$session_id" ] && [ -f "$pct_file" ]; then
  pct_int="$(cat "$pct_file" 2>/dev/null || echo "")"
  pct_int="${pct_int%%.*}"
  if [[ "$pct_int" =~ ^[0-9]+$ ]]; then
    cur_pct="$pct_int"
  fi
fi

# --- 緊急オーバーライド: 使用率が高ければマーカー無しでも許可 ---
if [ -n "$cur_pct" ] && [ "$cur_pct" -ge 85 ]; then
  log_decision allow "85% 以上(緊急)"
  exit 0
fi

# マーカーがあれば一回限りで消費(削除)する。
# 戻り値 0 = 有効なマーカーを消費した。失効マーカーは削除だけして 1 を返す。
#
# 引数 2 = マーカーの帰属モード:
#   "session" — session-scoped マーカー(ファイル名がこのセッションのもの)。
#               スタンプはこのセッションの使用率なので、そのまま乖離判定する。
#   "shared"  — プロジェクト直下の共有マーカー。スタンプの 2 行目にある
#               session_id が現セッションと一致するときだけ乖離判定に使う。
#               別セッションのスタンプは物差し(使用率)が別物なので使えず、
#               スタンプ無しと同じ短 TTL へフォールバックする。
try_consume_marker() {
  local path="$1" mode="${2:-shared}"
  if [ ! -f "$path" ]; then
    return 1
  fi

  local mtime stamp stamp_sid
  mtime="$(stat -f %m "$path" 2>/dev/null || stat -c %Y "$path" 2>/dev/null || echo 0)"
  [[ "$mtime" =~ ^[0-9]+$ ]] || mtime=0

  # 中身: 1 行目 = 置いた時点の使用率(整数)、2 行目 = 置いたセッション ID(shared のみ)
  stamp="$(sed -n '1p' "$path" 2>/dev/null | tr -d '[:space:]' || true)"
  stamp="${stamp%%.*}"
  [[ "$stamp" =~ ^[0-9]+$ ]] || stamp=""
  stamp_sid="$(sed -n '2p' "$path" 2>/dev/null | tr -d '[:space:]' || true)"

  rm -f "$path" 2>/dev/null || true

  # 絶対上限(置き忘れが翌日消費されるのを防ぐ)
  if [ "$mtime" -le 0 ] || [ $(( NOW - mtime )) -gt "$MARKER_TTL_SECS" ]; then
    return 1
  fi

  # shared マーカーのスタンプは、置いたセッションが現セッションのときだけ有効
  if [ -n "$stamp" ] && [ "$mode" = "shared" ]; then
    if [ -z "$stamp_sid" ] || [ "$stamp_sid" != "$session_id" ]; then
      stamp=""
    fi
  fi

  if [ -n "$stamp" ]; then
    # スタンプ付き: 置いた区切りから文脈が伸びていたら失効扱い。
    # 現在の使用率が取れない場合は判定材料が無いので許可へ倒す。
    if [ -n "$cur_pct" ] && [ "$cur_pct" -gt $(( stamp + MAX_PCT_DRIFT )) ]; then
      return 1
    fi
    return 0
  fi

  # スタンプ無し(または他セッションのスタンプ): 短い TTL だけ有効
  if [ $(( NOW - mtime )) -le "$UNSTAMPED_TTL_SECS" ]; then
    return 0
  fi
  return 1
}

# --- 区切りマーカー(session-scoped): git commit 直後の自動マーカー ---
# 60% 未満では使わず、消費もしない(続いている作業の途中の commit で要約しないため)
if [ -n "$session_id" ] && { [ -z "$cur_pct" ] || [ "$cur_pct" -ge "$COMMIT_MARKER_MIN_PCT" ]; }; then
  if try_consume_marker "$HOME/.claude/tmp/compact-ok-$session_id" session; then
    log_decision allow "commit 由来のマーカー"
    exit 0
  fi
fi

# --- 区切りマーカー(プロジェクト直下): cwd → git toplevel → main repo root ---
if [ -n "$cwd" ]; then
  marker_dirs=("$cwd")

  toplevel="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || true)"
  if [ -n "$toplevel" ] && [ "$toplevel" != "$cwd" ]; then
    marker_dirs+=("$toplevel")
  fi

  # worktree の場合、main repo root(共有 .git の親)も候補にする
  common_dir="$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  case "$common_dir" in
    */.git)
      main_root="${common_dir%/.git}"
      if [ -n "$main_root" ] && [ "$main_root" != "$cwd" ] && [ "$main_root" != "${toplevel:-}" ]; then
        marker_dirs+=("$main_root")
      fi
      ;;
  esac

  for dir in "${marker_dirs[@]}"; do
    if try_consume_marker "$dir/.compact-ok"; then
      log_decision allow ".compact-ok"
      exit 0
    fi
  done
fi

# --- それ以外は保留 ---
log_decision block "有効なマーカーなし"
jq -n '{
  decision: "block",
  reason: "区切りではありません: 有効な区切りマーカーが無いため auto-compact を保留しました。作業が一区切りつき、次の作業が今の細部を要らないなら `touch .compact-ok`(プロジェクト直下)してください。git commit の直後は自動でマーカーが付きますが、使うのは使用率 60% 以上のときだけです。マーカーは「置いた時点の使用率」を記録し、そこから 5 ポイント以上進んでいれば(= 別の作業が進行中とみなして)失効します。使用率の記録が無いマーカーは 15 分で失効します。使用率が 85% を超えた場合はマーカー無しでも自動許可します。"
}'
exit 0
