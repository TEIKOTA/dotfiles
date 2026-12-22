#!/usr/bin/env python3
"""アプリの設定（macOS の defaults）のうち、決めたキーだけを dotfiles に書き出す / 取り込む。

使い方:
  python3 -I scripts/macos-prefs.py export   # 今の Mac → macos/defaults/<domain>.plist
  python3 -I scripts/macos-prefs.py import   # macos/defaults/<domain>.plist → 今の Mac（既存の値に上書きでマージ）

plist をまるごと管理しないのは、利用統計の ID（MSAppCenterInstallId など）やウィンドウ位置、
アップデート確認の日時のように、端末ごと・時刻ごとに変わる値が混ざるため。残すキーは KEYS に列挙する。
取り込んだ後は、そのアプリを再起動すると反映される。
"""

import os
import plistlib
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "macos" / "defaults"

# domain -> 残すキー
KEYS = {
    # AltTab: 押したままにするキー（⌘）、表示の大きさ、メニューバーのアイコン、自動アップデート
    "com.lwouis.alt-tab-macos": [
        "holdShortcut",
        "appearanceSize",
        "menubarIcon",
        "menubarIconShown",
        "updatePolicy",
        "SUAutomaticallyUpdate",
        "SUEnableAutomaticChecks",
    ],
    # Rectangle: ショートカットの方式、メニューバーのアイコン、連続実行の動き、Todo モードのショートカット
    "com.knollsoft.Rectangle": [
        "allowAnyShortcut",
        "alternateDefaultShortcuts",
        "hideMenubarIcon",
        "subsequentExecutionMode",
        "reflowTodo",
        "toggleTodo",
        "SUEnableAutomaticChecks",
    ],
}


def read_domain(domain: str) -> dict:
    res = subprocess.run(["defaults", "export", domain, "-"], capture_output=True, check=False)
    if res.returncode != 0 or not res.stdout:
        return {}
    return plistlib.loads(res.stdout)


def export() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for domain, keys in KEYS.items():
        current = read_domain(domain)
        picked = {k: current[k] for k in keys if k in current}
        if not picked:
            print(f"skip {domain}: 設定が見つからない")
            continue
        path = OUT_DIR / f"{domain}.plist"
        path.write_bytes(plistlib.dumps(picked, fmt=plistlib.FMT_XML, sort_keys=True))
        print(f"export {domain}: {len(picked)} 個 → {path.relative_to(ROOT)}")


def import_() -> None:
    for domain in KEYS:
        path = OUT_DIR / f"{domain}.plist"
        if not path.exists():
            continue
        merged = read_domain(domain)
        merged.update(plistlib.loads(path.read_bytes()))
        tmp = OUT_DIR / f".{domain}.import.plist"
        tmp.write_bytes(plistlib.dumps(merged, fmt=plistlib.FMT_BINARY))
        try:
            subprocess.run(["defaults", "import", domain, str(tmp)], check=True)
        finally:
            tmp.unlink(missing_ok=True)
        print(f"import {domain}: 反映するにはアプリを再起動する")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "export":
        export()
    elif cmd == "import":
        import_()
    else:
        print(__doc__)
        sys.exit(os.EX_USAGE)
