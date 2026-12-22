#!/usr/bin/env bash
# japanese-final-guard.py（Stop hook: 最後の報告が英語なら書き直させる）の挙動テスト
# 退行注入: 各保護を外した写しで、対応する検査が失敗することも確かめる
set -uo pipefail

HOOK="$(cd "$(dirname "$0")/.." && pwd)/japanese-final-guard.py"
WORK="$(mktemp -d)"
PASS=0
FAIL=0
trap 'rm -rf "$WORK"' EXIT

EN="All 29 days of the schedule are done. I will check the image, then merge the schedule into one file."
JA="スケジュールの 29 日分が終わりました。画像を確かめてから、1 つのファイルにまとめます。"
# 地の文は短い日本語だけ。コードを除かずに数えると英語と誤判定される（英字が多く、日本語が 5% 未満）
JA_CODE='結果です。
```
PASS: 938 tests (skipped: 26)
bash tests/run-tests.sh --verbose --filter guard-bash --repeat 3
git log --oneline origin/main..HEAD
```'
JA_INLINE='実行: `scripts/setup-user-hooks.sh --claude --codex --git --dry-run --verbose --uninstall`'
SHORT_EN="Done."

payload() { # payload <text> [stop_hook_active]
  python3 -c 'import json,sys; print(json.dumps({"hook_event_name":"Stop","stop_hook_active":sys.argv[2]=="true","last_assistant_message":sys.argv[1]}))' "$1" "${2:-false}"
}

run() { # run <hook> <entrypoint> <stdin> → "block" / "allow"
  local out
  out="$(printf '%s' "$3" | CLAUDE_CODE_ENTRYPOINT="$2" python3 "$1" 2>/dev/null)"
  case "$out" in *'"block"'*) echo block ;; *) echo allow ;; esac
}

check() { # check <name> <expect> <got>
  if [ "$2" = "$3" ]; then
    echo "  ok   $1 (=$3)"
    PASS=$((PASS + 1))
  else
    echo "  FAIL $1 (expect=$2 got=$3)"
    FAIL=$((FAIL + 1))
  fi
}

suite() { # suite <hook>: 全検査を流し、失敗数を返す
  local hook="$1" before=$FAIL
  check "英語の最後の報告は止める" block "$(run "$hook" cli "$(payload "$EN")")"
  check "日本語は通す" allow "$(run "$hook" cli "$(payload "$JA")")"
  check "コード中心でも地の文が日本語なら通す" allow "$(run "$hook" cli "$(payload "$JA_CODE")")"
  check "インラインコード中心でも地の文が日本語なら通す" allow "$(run "$hook" cli "$(payload "$JA_INLINE")")"
  check "短い英語（40 字未満）は通す" allow "$(run "$hook" cli "$(payload "$SHORT_EN")")"
  check "stop_hook_active なら通す" allow "$(run "$hook" cli "$(payload "$EN" true)")"
  check "headless（sdk-cli）は通す" allow "$(run "$hook" sdk-cli "$(payload "$EN")")"
  check "知らない入口（デスクトップアプリなど）でも英語は止める" block "$(run "$hook" claude-desktop "$(payload "$EN")")"
  check "壊れた入力は通す" allow "$(run "$hook" cli 'not json')"
  check "last_assistant_message が無ければ通す" allow "$(run "$hook" cli '{"stop_hook_active":false}')"
  return $((FAIL - before))
}

echo "== 本体"
suite "$HOOK"

mutate() { # mutate <名前> <置換前> <置換後>: 写しに注入し、検査がどれか失敗することを確かめる
  local m="$WORK/$1.py" before_pass=$PASS before_fail=$FAIL
  python3 - "$HOOK" "$m" "$2" "$3" <<'PY' || { echo "  FAIL 注入できない: $1"; FAIL=$((FAIL + 1)); return; }
import sys
src, dst, old, new = sys.argv[1:]
text = open(src).read()
if text.count(old) != 1:
    sys.exit(3)
open(dst, "w").write(text.replace(old, new))
PY
  echo "== 退行注入: $1"
  suite "$m" >/dev/null
  local reds=$((FAIL - before_fail))
  PASS=$before_pass
  FAIL=$before_fail
  if [ "$reds" -gt 0 ]; then
    echo "  ok   red（$reds 件）"
    PASS=$((PASS + 1))
  else
    echo "  FAIL 保護を外しても red にならない"
    FAIL=$((FAIL + 1))
  fi
}

mutate no-loop-guard 'payload.get("stop_hook_active")' 'False'
mutate no-entrypoint '.startswith("sdk")' '.startswith("never")'
mutate no-code-strip 'prose = re.sub(r"```.*?```", " ", text, flags=re.S)' 'prose = text'
mutate no-inline-strip 'prose = re.sub(r"`[^`\n]*`", " ", prose)' 'pass'
mutate no-min-length 'latin >= MIN_LATIN and ' ''
mutate no-block 'if not isinstance(text, str) or not is_english(text):' 'if True:'

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
