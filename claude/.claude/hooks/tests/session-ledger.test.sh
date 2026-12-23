#!/usr/bin/env bash
# session-ledger.py の挙動テスト
set -uo pipefail

HOOK="$(cd "$(dirname "$0")/.." && pwd)/session-ledger.py"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SESSION_LEDGER_DIR="$WORK/store" CLAUDE_CODE_SESSION_ID="test-ledger"
PASS=0
FAIL=0

ok() { # 名前, 終了コード
  if [ "$2" -eq 0 ]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "NG: $1"; fi
}
fire() { printf '{"session_id":"%s","source":"%s"}' "${2:-test-ledger}" "$1" | python3 "$HOOK"; }

[ -z "$(fire compact)" ]; ok "登録が無ければ何も出さない" $?
python3 "$HOOK" use "$WORK/none.md" >/dev/null 2>&1; [ $? -ne 0 ]; ok "無い台帳は登録できない" $?

printf '# 台帳\n次の一手: 甲をする\n' > "$WORK/a b.md"
python3 "$HOOK" use "$WORK/a b.md" >/dev/null; ok "登録（空白を含むパス）" $?
fire compact | grep -q '次の一手: 甲をする'; ok "要約の直後に中身を出す" $?
fire resume | grep -q '次の一手: 甲をする'; ok "再開でも出す" $?
[ -z "$(fire startup)" ]; ok "新しい会話では出さない" $?
[ -z "$(fire compact other)" ]; ok "ほかのセッションには出さない" $?
[ -z "$(fire compact ../test-ledger)" ]; ok "番号に / があれば出さない" $?

python3 - "$WORK/a b.md" <<'P'
import sys
open(sys.argv[1], "w", encoding="utf-8").write("最初の行\n" + "あいうえお\n" * 8000 + "最後の行\n")
P
out="$(fire compact)"
[ "$(printf '%s' "$out" | python3 -c 'import sys; print(len(sys.stdin.buffer.read().decode()))')" -lt 10000 ]; ok "長い台帳でも 10,000 字に収まる" $?
printf '%s' "$out" | grep -q '最初の行'; ok "長い台帳の冒頭が入る" $?
printf '%s' "$out" | grep -q '最後の行'; ok "長い台帳の末尾が入る" $?
printf '%s' "$out" | grep -q 'Read で最後まで読む'; ok "長い台帳は全部読むよう言う" $?
LC_ALL=C PYTHONUTF8=0 fire compact | grep -q '最後の行'; ok "ASCII の locale でも落ちない" $?

rm "$WORK/a b.md"
fire compact | grep -q '読めません'; ok "台帳が消えていれば、そう言う" $?
printf 'x{' | python3 "$HOOK"; ok "読めない入力でも止めない" $?
python3 "$HOOK" off >/dev/null; [ -z "$(fire compact)" ]; ok "外したら出さない" $?

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
