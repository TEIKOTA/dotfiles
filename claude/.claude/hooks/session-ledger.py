#!/usr/bin/env python3
"""長い作業の台帳を、要約（compact）の直後に文脈へ差し込む（SessionStart hook。source は compact と resume）。

要約だけに頼ると、禁止や次の一手を書き漏らすことがある。台帳のファイルをセッションごとに登録しておくと、要約のたびに自動で入る。
登録が無いセッションでは何も出さない。失敗しても session を止めない（常に exit 0）。

使い方（Claude が Bash から。セッションの番号は CLAUDE_CODE_SESSION_ID）:
  python3 ~/.claude/hooks/session-ledger.py use <台帳のパス>   登録する
  python3 ~/.claude/hooks/session-ledger.py off                 外す（台帳は消さない）
  python3 ~/.claude/hooks/session-ledger.py show                差し込まれる文を見る
テスト: bash ~/.claude/hooks/tests/session-ledger.test.sh
"""
import json
import os
import re
import sys

# hook の出力は 10,000 字まで。超えると先頭 2,000 字だけになる（code.claude.com/docs/en/hooks）ので、余裕を持って収める
LIMIT = 9000
HEAD = 4000
STORE = os.path.expanduser(os.environ.get("SESSION_LEDGER_DIR", "~/.claude/tmp"))


def link(session):
    """登録のファイル。番号に使えない字があれば None."""
    return os.path.join(STORE, "ledger-" + session) if re.fullmatch(r"[A-Za-z0-9_-]+", session or "") else None


def registered(session):
    try:
        with open(link(session), encoding="utf-8") as handle:
            return handle.read().strip() or None
    except (OSError, TypeError):
        return None


def render(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            text = handle.read().strip()
    except OSError:
        return "## 作業の台帳\n登録してある台帳が読めません: %s\n作業を続ける前に、置き場所が変わっていないか確かめる。" % path
    top = "## 作業の台帳（要約の直後に自動で入れた）\n正本: %s\n要約と食い違えば台帳を、台帳と実物が食い違えば実物を正とする。" % path
    room = LIMIT - len(top) - 200
    if len(text) <= room:
        return "%s\n\n%s" % (top, text)
    head = text[:HEAD].rsplit("\n", 1)[0]
    tail = text[-(room - len(head)):]
    tail = tail.split("\n", 1)[1] if "\n" in tail else tail
    skipped = len(text) - len(head) - len(tail)
    note = "**長いので途中の %d 字を省いた。作業を続ける前に、上のファイルを Read で最後まで読む。**" % skipped
    return "%s\n%s\n\n%s\n\n…（省略）…\n\n%s" % (top, note, head, tail)


def emit(text):
    """locale が ASCII でも落ちないよう、UTF-8 の byte で出す."""
    sys.stdout.buffer.write((text + "\n").encode("utf-8"))


def command(args):
    session = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    target = link(session)
    if not target:
        sys.exit("セッションの番号が分かりません（CLAUDE_CODE_SESSION_ID）")
    if args[0] == "use" and len(args) == 2:
        path = os.path.abspath(os.path.expanduser(args[1]))
        if not os.path.isfile(path):
            sys.exit("台帳がありません: %s" % path)
        os.makedirs(STORE, exist_ok=True)
        with open(target, "w", encoding="utf-8") as handle:
            handle.write(path + "\n")
        emit("登録した: %s" % path)
    elif args == ["off"]:
        if os.path.exists(target):
            os.remove(target)
        emit("外した")
    elif args == ["show"]:
        path = registered(session)
        emit(render(path) if path else "登録なし")
    else:
        sys.exit("使い方: session-ledger.py use <パス> | off | show")


def hook():
    try:
        payload = json.load(sys.stdin)
        if payload.get("source") in ("compact", "resume"):
            path = registered(payload.get("session_id"))
            if path:
                emit(render(path))
    except Exception:  # 台帳の故障で session を止めない
        pass


if __name__ == "__main__":
    command(sys.argv[1:]) if len(sys.argv) > 1 else hook()
