---
name: cleanup-storage
description: Mac のストレージを整理するスキル。再生成できるキャッシュ類とマージ済み git worktree を同梱スクリプトで削除し、それ以外に溜まっている大きなデータを調べて削除候補を提示する。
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
4. スクリプト対象外で溜まっているものを調査する（下記）。候補は「A: 再生成・再取得できる」「B: 使用有無をユーザーが判断する」に分け、容量・最終使用日・再生成方法を表にして提示する。**B は必ずユーザーに選んでもらってから消す**（AskUserQuestion の multiSelect が便利）。
5. 繰り返し溜まる種類の新しい候補を見つけたら、`scripts/clean-up.sh` への追加を提案する。

## 調査の観点

- `du -xhd1 ~ ~/Library ~/Library/{Caches,Application\ Support,Containers,Group\ Containers,Developer}` と `/Applications /Library /usr/local /opt /private/var`
- `/System/Volumes/Data/System/Library/AssetsV2`（iOS シミュレータランタイムがここに入る。`xcrun simctl runtime list` で確認し、古いものは `xcrun simctl runtime delete <ID>`）
- `find ~ /Library -xdev -type f -size +1G` で巨大ファイル。iCloud Drive は `ls -lO` で `dataless` ならローカル容量を使っていない
- Ollama/LM Studio/whisper などのモデル、conda env（`conda-meta/history` の日付）、TeX Live の旧年版、Android SDK/AVD、Xcode Archives
- git worktree（`~/worktrees/*/*`、`~/*/.claude/worktrees/*`）。マージ判定は squash マージがあるため `gh pr list --head <branch> --state all` で見る

## 注意点

- 合計が使用量と合わないときは、`/System/Volumes/Data` 直下の `du` と `diskutil apfs list` を確認する。
- `/Library/Developer/CoreSimulator/Caches/dyld` の使用中ランタイム分と `Images/Inbox` は SIP 保護で、sudo でも消せない。ランタイムを消せば対応する dyld キャッシュは消える。
- root 所有のもの（`/usr/local/texlive/<年>` など）は、ユーザーに `! sudo rm -rf ...` を入力してもらう。
- zsh では一致しないワイルドカードがコマンド全体を中断させる。`find ... -name 'X*' -exec rm -rf {} +` を使う。
- 削除直後に空き容量が増えないのは、macOS アップデート用ローカルスナップショット（`tmutil listlocalsnapshots /`）や APFS の反映遅延が原因のことがある。
- 待機に `sleep` やポーリングループは使わない（hook で拒否される）。完了を待つときは run_in_background を使う。
