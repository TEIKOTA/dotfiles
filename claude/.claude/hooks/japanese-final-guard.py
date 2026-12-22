#!/usr/bin/env python3
"""Stop hook: 最後の報告が英語なら止めて、日本語で書き直させる（2026-10-16 の決定）。

ターンの途中の経過報告は settings.json の "language": "japanese" に任せ、ここでは最後の報告だけを見る。
- headless（claude -p や SDK。CLAUDE_CODE_ENTRYPOINT が sdk- で始まる）の出力は書き直させない。
  この変数は公式文書に無いので、知らない値（デスクトップアプリ・IDE など）では止める側に倒す（黙って効かなくならないように）
- stop_hook_active（この hook で継続中）なら通す（書き直しを再検査せず、無限ループにしない）
- 入力が読めない・last_assistant_message が無い場合は通す（fail-open）
判定: コードブロック・インラインコード・URL を除いた残りで、英字が 40 文字以上あり、
日本語の文字が英字と合わせた数の 5% 未満なら英語とみなす。
集計（効果の測り直し）: python3 -I ~/.claude/hooks/lang-scan.py <出力先.json>
テスト: bash ~/.claude/hooks/tests/japanese-final-guard.test.sh
"""
import json
import os
import re
import sys

JA = re.compile(r"[぀-ヿ㐀-鿿ｦ-ﾟ]")
LATIN = re.compile(r"[A-Za-z]")
MIN_LATIN = 40
MAX_JA_RATIO = 0.05
REASON = (
    "最後の報告が英語だった。同じ内容を日本語で書き直して出す"
    "（コード・コマンド・識別子・英語の出力の引用は英語のままでよい）"
)


def is_english(text):
    prose = re.sub(r"```.*?```", " ", text, flags=re.S)
    prose = re.sub(r"`[^`\n]*`", " ", prose)
    prose = re.sub(r"https?://\S+", " ", prose)
    ja = len(JA.findall(prose))
    latin = len(LATIN.findall(prose))
    return latin >= MIN_LATIN and ja / (ja + latin) < MAX_JA_RATIO


def main():
    if os.environ.get("CLAUDE_CODE_ENTRYPOINT", "cli").startswith("sdk"):
        return 0
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return 0
    if not isinstance(payload, dict) or payload.get("stop_hook_active"):
        return 0
    text = payload.get("last_assistant_message")
    if not isinstance(text, str) or not is_english(text):
        return 0
    print(json.dumps({"decision": "block", "reason": REASON}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
