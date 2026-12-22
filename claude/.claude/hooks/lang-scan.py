#!/usr/bin/env python3
"""Count English-drift in assistant prose (interactive Claude Code transcripts since 2026-09-25).

A text block is "English" when it has >= 40 Latin letters and Japanese chars are < 5% of letters.
For each English block, record what immediately preceded it (the previous record kind).
usage: python3 -I lang_scan.py <out.json>
"""
import collections
import glob
import json
import os
import re
import sys

JA = re.compile(r"[぀-ヿ一-鿿]")
LAT = re.compile(r"[A-Za-z]")


def classify(text):
    # code fences and inline code are not prose
    prose = re.sub(r"```.*?```", " ", text, flags=re.S)
    prose = re.sub(r"`[^`]*`", " ", prose)
    prose = re.sub(r"https?://\S+", " ", prose)
    ja, lat = len(JA.findall(prose)), len(LAT.findall(prose))
    if lat < 40 and ja < 5:
        return "short"
    if ja == 0 or ja / max(1, ja + lat) < 0.05:
        return "en"
    return "ja"


stats = collections.Counter()
per_session = collections.defaultdict(collections.Counter)
preceded = collections.Counter()
final_vs_mid = collections.Counter()
user_lang_fix = []
examples = []
since_last_user = collections.Counter()
for path in glob.glob(os.path.expanduser("~/.claude/projects/*/*.jsonl")):
    if "-private-tmp" in path or os.path.getmtime(path) < 1758758400:
        continue
    prev_kind = "start"
    tools_since_user = 0
    pending = []  # assistant text blocks in current turn
    for line in open(path, errors="replace"):
        try:
            d = json.loads(line)
        except Exception:
            continue
        if d.get("entrypoint") and d.get("entrypoint") != "cli":
            continue
        ts = d.get("timestamp", "")
        if ts and ts[:10] < "2026-09-25":
            continue
        t = d.get("type")
        if d.get("isSidechain"):
            continue
        msg = d.get("message") if isinstance(d.get("message"), dict) else None
        if t == "user" and msg:
            c = msg.get("content")
            if isinstance(c, str) or (isinstance(c, list) and any(isinstance(p, dict) and p.get("type") == "text" for p in c)):
                text = c if isinstance(c, str) else " ".join(p.get("text", "") for p in c if isinstance(p, dict) and p.get("type") == "text")
                if not d.get("isMeta") and not text.startswith("<"):
                    if re.search(r"in japanese|日本語で", text, re.I) and len(text) < 80:
                        user_lang_fix.append((ts[:16], os.path.basename(os.path.dirname(path))[-25:], text[:60]))
                    if pending:
                        final_vs_mid[("final", pending[-1])] += 1
                        for k in pending[:-1]:
                            final_vs_mid[("mid", k)] += 1
                    pending = []
                    prev_kind = "user_prompt"
                    tools_since_user = 0
                    continue
            if isinstance(c, list) and any(isinstance(p, dict) and p.get("type") == "tool_result" for p in c):
                prev_kind = "tool_result"
                tools_since_user += 1
                continue
        if t == "assistant" and msg and isinstance(msg.get("content"), list):
            for p in msg["content"]:
                if not isinstance(p, dict):
                    continue
                if p.get("type") == "text":
                    k = classify(p.get("text", ""))
                    if k == "short":
                        continue
                    stats[k] += 1
                    sess = os.path.basename(path)[:8]
                    per_session[sess][k] += 1
                    pending.append(k)
                    if k == "en":
                        preceded[prev_kind] += 1
                        b = "0" if tools_since_user == 0 else "1-5" if tools_since_user <= 5 else "6-20" if tools_since_user <= 20 else "21+"
                        since_last_user[b] += 1
                        if len(examples) < 12:
                            examples.append((ts[:16], os.path.basename(os.path.dirname(path))[-25:], prev_kind, tools_since_user, p.get("text", "")[:120].replace("\n", " ")))
                    prev_kind = "assistant_text"
                elif p.get("type") == "tool_use":
                    prev_kind = "tool_use"
        elif t == "attachment":
            a = d.get("attachment") or {}
            if isinstance(a, dict) and a.get("type") in ("queued_command", "task_reminder"):
                prev_kind = "notification"
        elif t == "system" and d.get("subtype") == "compact_boundary":
            prev_kind = "compact"

# ja-baseline: tool counts for ja blocks too would need a second pass; keep english-centric stats
res = {
    "blocks": stats,
    "en_ratio": stats["en"] / max(1, stats["en"] + stats["ja"]),
    "en_preceded_by": preceded,
    "en_tools_since_user_prompt": since_last_user,
    "final_vs_mid": {f"{a}/{b}": v for (a, b), v in final_vs_mid.items()},
    "sessions_with_en": sum(1 for s in per_session.values() if s["en"]),
    "sessions": len(per_session),
    "user_lang_fix_prompts": user_lang_fix,
    "examples": examples,
}
json.dump(res, open(sys.argv[1], "w"), ensure_ascii=False, indent=1, default=str)
print(json.dumps({k: res[k] for k in ("blocks", "en_ratio", "en_preceded_by", "en_tools_since_user_prompt", "final_vs_mid", "sessions_with_en", "sessions")}, ensure_ascii=False, default=str))
print("user fixes:", len(user_lang_fix))
for u in user_lang_fix[:10]:
    print(" ", u)
for e in examples:
    print(" ", e)
