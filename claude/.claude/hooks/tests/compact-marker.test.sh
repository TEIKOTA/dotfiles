#!/usr/bin/env bash
# guard-auto-compact.sh / stamp-compact-ok-marker.sh の挙動テスト
set -uo pipefail

GUARD="$(cd "$(dirname "$0")/.." && pwd)/guard-auto-compact.sh"
STAMP="$(cd "$(dirname "$0")/.." && pwd)/stamp-compact-ok-marker.sh"
SID="test-compact-hooks-$$"
PCT="$HOME/.claude/tmp/compact-pct-$SID"
SESSION_MARKER="$HOME/.claude/tmp/compact-ok-$SID"
WORK="$(mktemp -d)"
PASS=0
FAIL=0

cleanup() { rm -rf "$WORK"; rm -f "$PCT" "$SESSION_MARKER"; }
trap cleanup EXIT

mkdir -p "$HOME/.claude/tmp"

export COMPACT_GUARD_LOG="$WORK/guard.log"  # 本物の記録を汚さない
run_guard() {
  printf '{"session_id":"%s","cwd":"%s"}' "$SID" "$WORK" | bash "$GUARD" 2>/dev/null
}

# 期待: "allow"(空出力) or "block"
check() {
  local name="$1" expect="$2" out
  out="$(run_guard)"
  local got="allow"
  case "$out" in *'"block"'*) got="block" ;; esac
  if [ "$got" = "$expect" ]; then
    echo "  ok   $name (=$got)"
    PASS=$((PASS + 1))
  else
    echo "  FAIL $name: expected $expect, got $got"
    echo "       output: $out"
    FAIL=$((FAIL + 1))
  fi
}

set_pct() { printf '%s' "$1" > "$PCT"; }
age_file() { touch -t "$(date -v-"$2"M +%Y%m%d%H%M)" "$1"; }  # macOS date

echo "== guard-auto-compact.sh =="

set_pct 45
rm -f "$WORK/.compact-ok"
check "マーカー無し -> block" block

set_pct 45
printf '43\n%s\n' "$SID" > "$WORK/.compact-ok"
check "スタンプ付き(同一セッション)・差 2pt -> allow" allow
[ -f "$WORK/.compact-ok" ] && { echo "  FAIL 消費されていない"; FAIL=$((FAIL+1)); } || { echo "  ok   消費(削除)された"; PASS=$((PASS+1)); }

set_pct 45
printf '30\n%s\n' "$SID" > "$WORK/.compact-ok"
check "スタンプ付き(同一セッション)・差 15pt(作業が進んだ) -> block" block
[ -f "$WORK/.compact-ok" ] && { echo "  FAIL 失効マーカーが残っている"; FAIL=$((FAIL+1)); } || { echo "  ok   失効マーカーも削除された"; PASS=$((PASS+1)); }

set_pct 45
printf '40\n%s\n' "$SID" > "$WORK/.compact-ok"
check "スタンプ付き(同一セッション)・差 5pt(境界・許容内) -> allow" allow

set_pct 46
printf '40\n%s\n' "$SID" > "$WORK/.compact-ok"
check "スタンプ付き(同一セッション)・差 6pt(境界超え) -> block" block

set_pct 45
: > "$WORK/.compact-ok"
check "スタンプ無し・直後 -> allow" allow

set_pct 45
: > "$WORK/.compact-ok"
age_file "$WORK/.compact-ok" 20
check "スタンプ無し・20 分前 -> block" block

set_pct 45
printf '30\n%s\n' "$SID" > "$WORK/.compact-ok"
age_file "$WORK/.compact-ok" 500
check "スタンプ付き・6 時間超 -> block" block

# 別セッションのスタンプは物差しが別 -> 短 TTL フォールバック
set_pct 45
printf '10\nother-session-id\n' > "$WORK/.compact-ok"
check "別セッションのスタンプ・直後 -> allow(短TTL扱い。乖離35ptでもblockしない)" allow

set_pct 45
printf '44\nother-session-id\n' > "$WORK/.compact-ok"
age_file "$WORK/.compact-ok" 20
check "別セッションのスタンプ・20 分前 -> block(短TTL失効)" block

set_pct 90
rm -f "$WORK/.compact-ok"
check "使用率 85% 以上・マーカー無し -> allow(緊急)" allow

set_pct 62
rm -f "$WORK/.compact-ok"
printf '61\n' > "$SESSION_MARKER"
check "session マーカー(commit 由来)・60% 以上・差 1pt -> allow" allow

set_pct 62
printf '37\n' > "$SESSION_MARKER"
check "session マーカー・差 25pt -> block" block

set_pct 45
printf '44\n' > "$SESSION_MARKER"
check "session マーカー・60% 未満 -> block(commit 由来は使わない)" block
if [ -f "$SESSION_MARKER" ]; then echo "  ok   60% 未満では session マーカーを消費せず残す"; PASS=$((PASS+1));
else echo "  FAIL 60% 未満で session マーカーが消費された"; FAIL=$((FAIL+1)); fi
rm -f "$SESSION_MARKER"

rm -f "$PCT"
printf '30\n%s\n' "$SID" > "$WORK/.compact-ok"
check "使用率が取得できない -> スタンプ判定せず allow" allow

echo
echo "== stamp-compact-ok-marker.sh =="

set_pct 37
: > "$WORK/.compact-ok"
printf '{"session_id":"%s","cwd":"%s","tool_input":{"command":"ls"}}' "$SID" "$WORK" | bash "$STAMP" 2>/dev/null
got_pct="$(sed -n 1p "$WORK/.compact-ok" | tr -d '[:space:]')"
got_sid="$(sed -n 2p "$WORK/.compact-ok" | tr -d '[:space:]')"
if [ "$got_pct" = "37" ] && [ "$got_sid" = "$SID" ]; then echo "  ok   空マーカーに使用率+セッションIDがスタンプされた (=$got_pct/$got_sid)"; PASS=$((PASS+1));
else echo "  FAIL スタンプ形式が不正 (pct='$got_pct' sid='$got_sid')"; FAIL=$((FAIL+1)); fi

set_pct 55
printf '{"session_id":"%s","cwd":"%s","tool_input":{"command":"ls"}}' "$SID" "$WORK" | bash "$STAMP" 2>/dev/null
got_pct="$(sed -n 1p "$WORK/.compact-ok" | tr -d '[:space:]')"
if [ "$got_pct" = "37" ]; then echo "  ok   スタンプ済みは上書きされない (=$got_pct)"; PASS=$((PASS+1));
else echo "  FAIL 上書きされた (got='$got_pct')"; FAIL=$((FAIL+1)); fi

rm -f "$PCT"
: > "$WORK/.compact-ok"
printf '{"session_id":"%s","cwd":"%s","tool_input":{"command":"ls"}}' "$SID" "$WORK" | bash "$STAMP" 2>/dev/null
if [ ! -s "$WORK/.compact-ok" ]; then echo "  ok   使用率不明ならスタンプしない"; PASS=$((PASS+1));
else echo "  FAIL 使用率不明なのに書いた"; FAIL=$((FAIL+1)); fi

echo
echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
