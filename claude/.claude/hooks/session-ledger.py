#!/usr/bin/env python3
"""要約（compact）で忘れないための hook。

要約の前（PreCompact）: 要約に必ず残す項目を指示する。
要約の後（SessionStart の compact）: 登録した台帳を文脈に戻す。登録が無ければ、利用者の直近の発言を会話の記録から原文のまま戻す。
再開（SessionStart の resume）: 台帳だけを戻す（会話はそのまま残っているため）。
分岐した会話（/branch など）は番号が変わるので、元の会話の登録を引き継ぐ。
失敗しても session を止めない（常に exit 0）。

使い方（Claude が Bash から。セッションの番号は CLAUDE_CODE_SESSION_ID）:
  python3 ~/.claude/hooks/session-ledger.py use <台帳のパス>   登録する
  python3 ~/.claude/hooks/session-ledger.py off                 外す（台帳は消さない）
  python3 ~/.claude/hooks/session-ledger.py show                差し込まれる文を見る
テスト: bash ~/.claude/hooks/tests/session-ledger.test.sh
"""
import glob
import json
import os
import re
import sys
from itertools import islice

# hook の出力は 10,000 字まで。超えると先頭 2,000 字だけになる（code.claude.com/docs/en/hooks）ので、余裕を持って収める
LIMIT = 9000
HEAD = 4000
MUST = 2500  # 省く所から拾う「いま・次の一手・禁止」の合計の字数
MUST_WORDS = r"(いま|今の|現在地|次の一手|禁止|してはいけない|やらないこと)"
SAID_TOTAL = 6000  # 戻す発言の合計の字数（新しいものから入れる）
SAID_EACH = 600  # 1 つの発言の上限
KEEP = """要約には、次を必ず残す。
- 利用者の指示・禁止・好みは、言い換えずに原文のまま引用する。期限や回数などの条件も落とさない。
- 決めたことと理由。却下した案も残す。
- 承認の状態。何が承認済みで、何が承認待ちかを、対象（PR の番号・ファイル・計算機）ごとに書く。承認は、その時に聞いた範囲だけのものとして書く。
- 今動いているもの（子のエージェント・裏の処理・予定・他のセッションとの約束）。
- 確かめた事実と、まだ確かめていないことを分ける。数値・パス・commit の番号は正確に写す。
- 次の一手。"""
STORE = os.path.expanduser(os.environ.get("SESSION_LEDGER_DIR", "~/.claude/tmp"))


def link(session):
    """登録のファイル。番号に使えない字があれば None."""
    return os.path.join(STORE, "ledger-" + session) if re.fullmatch(r"[A-Za-z0-9_-]+", session or "") else None


def forked_from(transcript):
    """分岐した会話なら、元の会話の番号を返す（分岐の印は、写された発言に付くので記録の始めにある）."""
    try:
        with open(transcript, encoding="utf-8", errors="replace") as handle:
            for line in islice(handle, 50):
                try:
                    return json.loads(line)["forkedFrom"]["sessionId"]
                except (ValueError, KeyError, TypeError):
                    continue
    except (OSError, TypeError):
        pass
    return None


def registered(session, transcript):
    """登録した台帳のパス。登録が無ければ分岐元をたどる。空の登録は「外した」印なので、たどらない."""
    seen = set()
    while link(session) and session not in seen:
        seen.add(session)
        try:
            with open(link(session), encoding="utf-8") as handle:
                return handle.read().strip() or None
        except OSError:
            session = forked_from(transcript)
            transcript = os.path.join(os.path.dirname(transcript or ""), "%s.jsonl" % session)
    return None


def must(text, start, end):
    """省く所（start〜end）から、いま・次の一手・禁止の節（見出しから次の見出しまで）と、その語で始まる行を拾う."""
    titles = re.findall(r"(?m)^#.*", text[:start])
    out, inside = [], bool(titles and re.search(MUST_WORDS, titles[-1]))  # 冒頭の節が途中で切れたら、続きから拾う
    for line in text[start:end].split("\n"):
        if line.startswith("#"):
            inside = bool(re.search(MUST_WORDS, line))
        if inside or re.match(r"[\s\-*+>・]*" + MUST_WORDS, line):
            out.append(line)
    return clip("\n".join(out).strip(), MUST)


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
    base, spare = len(text) - (room - len(head)), 0
    while True:  # 拾った分だけ末尾を短くして拾い直す（spare は増えるだけで、上限は MUST + 100 ほど）
        end = text.find("\n", base + spare) + 1 or base + spare  # 行の途中で切らない
        kept = must(text, len(head), end)
        if not kept or len(kept) + 100 <= spare:
            break
        spare = len(kept) + 100
    tail = text[end:]
    skipped = len(text) - len(head) - len(tail) - len(kept)
    note = "**長いので途中の %d 字を省いた。全文は読まず、要る所だけ検索して読む。先に、済んだ分を別のファイルへ移して短くし、いまの作業・次の一手・禁止を冒頭に置く。**" % skipped
    middle = "…（省略）…\n\n（省いた所にあった、いま・次の一手・禁止）\n%s\n\n…（省略）…" % kept if kept else "…（省略）…"
    return "%s\n%s\n\n%s\n\n%s\n\n%s" % (top, note, head, middle, tail)


def clip(text, limit):
    if len(text) <= limit:
        return text
    return "%s …（%d 字を省略）… %s" % (text[:limit * 2 // 3], len(text) - limit, text[-(limit // 3):])


def texts(entry):
    content = (entry.get("message") or {}).get("content")
    if isinstance(content, list):
        content = "\n".join(x.get("text", "") for x in content if isinstance(x, dict) and x.get("type") == "text")
    return content if isinstance(content, str) else ""


def current(transcript):
    """今の会話につながる行だけを古い順に返す（巻き戻して捨てた枝の発言は入れない）."""
    entries, last = {}, None
    with open(transcript, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            try:
                entry = json.loads(line)
            except ValueError:
                continue
            if isinstance(entry, dict) and entry.get("uuid") and not entry.get("isSidechain"):
                last = entry["uuid"]
                entries[last] = entry
    chain = []
    while last in entries:
        entry = entries.pop(last)  # 取り出すので、輪になっていても止まる
        chain.append(entry)
        last = entry.get("parentUuid") or entry.get("logicalParentUuid")  # 要約の境目は logicalParentUuid でつながる
    return chain[::-1]


def said(transcript):
    """会話の記録から、利用者本人の発言（origin が human）を古い順に返す。短い返事には、直前の Claude の問いを添える."""
    out, asked = [], ""
    for entry in current(transcript):
        if entry.get("type") == "assistant":
            asked = texts(entry).strip() or asked
            continue
        if entry.get("type") != "user" or (entry.get("origin") or {}).get("kind") != "human":
            continue
        text = re.sub(r"<system-reminder>.*?</system-reminder>", "", texts(entry), flags=re.S)
        name = re.search(r"<command-name>(.*?)</command-name>", text)
        if name:
            args = re.search(r"<command-args>(.*?)</command-args>", text, re.S)
            text = "%s %s" % (name.group(1), args.group(1) if args else "")
        text = re.sub(r"<pasted_content[^>]*>(.*?)</pasted_content[^>]*>", lambda m: "［貼り付け: %s］" % clip(m.group(1).strip(), 200), text, flags=re.S).strip()
        if not text:
            continue
        item = "- " + clip(text, SAID_EACH).replace("\n", "\n  ")
        if len(text) <= 40 and asked:
            item += "\n  （直前の Claude の文: %s）" % clip(asked.split("\n\n")[-1].replace("\n", " "), 300)
        out.append(item)
    return out


def recall(transcript):
    items = said(transcript)
    kept, size = [], 0
    for item in reversed(items):
        if size + len(item) > SAID_TOTAL:
            break
        kept.insert(0, item)
        size += len(item) + 1
    if not kept:
        return ""
    return "\n".join([
        "## 利用者の直近の発言（要約の直後に、会話の記録から原文のまま入れた。全 %d 件のうち新しい %d 件、古い順）" % (len(items), len(kept)),
        "要約と食い違えば、こちらを正とする。すでに済んだ依頼もあるので、やり直さない。承認は、その時に聞いた範囲だけに効く。",
        "細部が要るときは、会話の記録を検索する: %s" % transcript, "", *kept])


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
        os.makedirs(STORE, exist_ok=True)
        open(target, "w").close()  # 消すと、分岐元の登録をまた引き継いでしまう
        emit("外した")
    elif args == ["show"]:
        path = registered(session, next(iter(glob.glob(os.path.expanduser("~/.claude/projects/*/%s.jsonl" % session))), None))
        emit(render(path) if path else "登録なし")
    else:
        sys.exit("使い方: session-ledger.py use <パス> | off | show")


def hook():
    try:
        payload = json.load(sys.stdin)
        if payload.get("hook_event_name") == "PreCompact":
            emit(KEEP)
        elif payload.get("source") in ("compact", "resume"):
            path = registered(payload.get("session_id"), payload.get("transcript_path"))
            text = render(path) if path else recall(payload["transcript_path"]) if payload["source"] == "compact" else ""
            if text:
                emit(text)
    except Exception:  # hook の故障で session を止めない
        pass


if __name__ == "__main__":
    command(sys.argv[1:]) if len(sys.argv) > 1 else hook()
