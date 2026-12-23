#!/usr/bin/env python3
"""~/.claude/settings.json に、dotfiles が持つ分だけを書き足す（何度流しても同じ結果）。

settings.json は Claude Code や project-template の harness/install.py も書き換えるので、リンクにはしない。
ここで触るのは下の SETTINGS のキー・env・dotfiles の hook の登録だけ。autoMode と permissions は harness が持つので触らない。
書く前に ~/.dotfiles-backup/<時刻>-claude-settings/ へ写す。
"""
import json
import shutil
import time
from pathlib import Path

PATH = Path.home() / ".claude/settings.json"
HOOKS = "$HOME/.claude/hooks"

SETTINGS = {
    "language": "japanese",
    "statusLine": {"type": "command", "command": 'bash "$HOME/.claude/statusline.sh"'},
    # Co-Authored-By と PR の文は付けない（セッションの URL の行は残す）
    "attribution": {"commit": "", "pr": ""},
}
ENV = {
    "CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY": "1",
}
# (イベント, matcher, command)
HOOK_ENTRIES = [
    ("Stop", None, f'python3 "{HOOKS}/japanese-final-guard.py"'),
    # 要約の前に残す項目を指示し、直後に台帳（無ければ利用者の直近の発言）を戻す
    ("PreCompact", None, f'python3 "{HOOKS}/session-ledger.py"'),
    ("SessionStart", "compact|resume", f'python3 "{HOOKS}/session-ledger.py"'),
    # rtk: Bash のコマンドを `rtk …` に書き換えて出力を縮める（rtk init -g が入れるものと同じ。説明は RTK.md）。
    # auto mode でも、ターミナルの対話のセッションでは settings の command hook の書き換えは拒まれない（公式 hooks.md）
    ("PreToolUse", "Bash", "rtk hook claude"),
]
# 前の書き方（消す）
OLD_KEYS = ["includeCoAuthoredBy", "voiceEnabled"]
# 自動の要約は Claude Code の既定（auto）に任せる。割合の指定が残ると、既定の窓が 40 万から 100 万トークンに広がる
OLD_ENV = ["CLAUDE_CODE_AUTO_COMPACT_WINDOW", "CLAUDE_AUTOCOMPACT_PCT_OVERRIDE"]
OLD_SCRIPTS = {"guard-auto-compact.sh", "stamp-compact-ok-marker.sh"}


def script_name(command: str) -> str:
    return command.rstrip('"').rsplit("/", 1)[-1]


def main() -> None:
    data = json.loads(PATH.read_text()) if PATH.exists() else {}
    before = json.dumps(data, sort_keys=True)

    data.update(SETTINGS)
    for k in OLD_KEYS:
        data.pop(k, None)
    env = data.setdefault("env", {})
    env.update(ENV)
    for k in OLD_ENV:
        env.pop(k, None)

    # dotfiles の hook は、書き方（フルパスか $HOME か）に関わらず、同じスクリプト名の登録を外してから入れ直す
    ours = {script_name(c) for _, _, c in HOOK_ENTRIES} | OLD_SCRIPTS
    hooks = data.setdefault("hooks", {})
    for event, groups in list(hooks.items()):
        for g in groups:
            g["hooks"] = [h for h in g.get("hooks", []) if script_name(h.get("command", "")) not in ours]
        hooks[event] = [g for g in groups if g["hooks"]]
    for event, matcher, command in HOOK_ENTRIES:
        group = {"hooks": [{"type": "command", "command": command}]}
        if matcher:
            group = {"matcher": matcher, **group}
        hooks.setdefault(event, []).append(group)
    for event in [e for e, g in hooks.items() if not g]:
        del hooks[event]

    if json.dumps(data, sort_keys=True) == before:
        print("claude settings: 変更なし")
        return
    if PATH.exists():
        backup = Path.home() / f".dotfiles-backup/{time.strftime('%Y%m%d-%H%M%S')}-claude-settings"
        backup.mkdir(parents=True, exist_ok=True)
        shutil.copy2(PATH, backup / "settings.json")
        print(f"claude settings: 元のファイルを {backup} に退避")
    PATH.parent.mkdir(parents=True, exist_ok=True)
    PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    print("claude settings: 書き足した")


if __name__ == "__main__":
    main()
