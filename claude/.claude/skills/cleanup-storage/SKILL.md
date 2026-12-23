---
name: cleanup-storage
description: Mac のストレージを整理するスキル。再生成できるキャッシュ類とマージ済み git worktree を同梱スクリプトで削除し、それ以外に溜まっている大きなデータを disk-inventory の走査で調べて削除候補を提示する。
disable-model-invocation: true
---

# cleanup-storage

Mac のストレージ逼迫時に、(1) 定期クリーンアップスクリプトを実行し、(2) 新たに溜まった大きなデータを調査して削除候補を出す。

## 同梱スクリプト

`~/clean-up.sh` と `~/clean-worktrees.sh` はこのディレクトリの `scripts/` へのシンボリックリンク。どちらも `--dry-run` で削除対象と容量を表示するだけになる。

| スクリプト | 対象 |
|---|---|
| `scripts/clean-up.sh` | Xcode DerivedData・DocumentationCache、利用不可シミュレータ、swiftpm/pip/pnpm/Playwright/pyright/npm キャッシュ、`brew cleanup`、`conda clean -a`、実機インストール差分、7日より古いログ、Codex 旧リリース、ブラウザ・Spotify キャッシュ（起動中ならスキップ） |
| `scripts/clean-worktrees.sh` | PR が MERGED・`git status` が空・HEAD が PR 最終コミットと一致・どのプロセスの cwd でもない worktree を `git worktree remove`（ブランチは残す） |

## 手順

1. `df -h /System/Volumes/Data` で現状を記録する。
2. 両スクリプトを `--dry-run` で実行し、削除対象と容量をユーザーに見せる。
3. ユーザーの了承後に本実行し、前後の空き容量を報告する。
4. スクリプト対象外で溜まっているものは、`~/disk-inventory` の CLI で調べる（下記）。自前の `du`・`find` で調べ直さない。
5. 候補を容量・根拠・再生成方法の表にして見せる。札 A（再生成できる）・C（参照切れ）・D（重複）は了承を得てから消す。札 B（古いだけ）は削除候補ではないので、**必ずユーザーに選んでもらってから消す**（AskUserQuestion の multiSelect が便利）。
6. 繰り返し溜まる種類の新しい候補を見つけたら、`scripts/clean-up.sh` への追加を提案する。足したら `~/disk-inventory/disk_inventory/classify.py` の `A_FIXED` も合わせる。

## 調査（disk-inventory）

```sh
cd ~/disk-inventory
bin/disk-inventory report --growth --stdout      # 前回の走査から増えた場所。まず見る（週次の走査が日曜 04:00 に走る）
bin/disk-inventory scan && bin/disk-inventory classify   # 走査が古い、または大きく消した後だけ取り直す
bin/disk-inventory report --candidates           # 札ごとの候補・根拠・削除コマンド（提示だけで、何も消さない）
bin/disk-inventory report --html                 # 人が見る地図（~/reports/disk-inventory-<日付>.html）
```

- 週次の走査は重複（札 D）を調べない。D も見たいときは `bin/disk-inventory classify` を流す（大きい file を読むので時間がかかる）。
- 読めない場所を数えたいときは、`scan` が出す `sudo … du …` の 1 行をユーザーに打ってもらい、`scan --merge-sudo <出力>` で合わせる。
- 札の規則と JSON の項目は `~/disk-inventory/README.md`、既知の発生源・安全に消す手順・過去の事例は `~/disk-inventory/docs/process/cleanup-playbook.md`。
- 規則に無くて札が付かない大きいもの（モデル、TeX Live の旧年版、Android SDK/AVD、Xcode Archives など）は、HTML か JSON の `rows` で大きい順に見る。

## 注意点

- 合計が使用量と合わない分は、走査の `unknown_bytes` に出る（読めない場所・スナップショットなど）。「消せるものが無い」ではなく「測れていない」。
- `/Library/Developer/CoreSimulator/Caches/dyld` の使用中ランタイム分と `Images/Inbox` は SIP 保護で、sudo でも消せない。ランタイムを消せば対応する dyld キャッシュは消える。
- root 所有のもの（`/usr/local/texlive/<年>` など）は、ユーザーに `! sudo rm -rf ...` を入力してもらう。
- zsh では一致しないワイルドカードがコマンド全体を中断させる。`find ... -name 'X*' -exec rm -rf {} +` を使う。
- 削除直後に空き容量が増えないのは、macOS アップデート用ローカルスナップショット（`tmutil listlocalsnapshots /`）や APFS の反映遅延が原因のことがある。
- 待機に `sleep` やポーリングループは使わない（hook で拒否される）。完了を待つときは run_in_background を使う。
