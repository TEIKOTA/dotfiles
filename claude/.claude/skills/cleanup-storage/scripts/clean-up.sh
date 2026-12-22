#!/usr/bin/env bash
# 再生成・再取得できるキャッシュ類だけを消す定期クリーンアップ。
#   ~/clean-up.sh            実行（削除する）
#   ~/clean-up.sh --dry-run  何がどれだけ消えるか表示のみ
# 対象はすべて「消しても次回ビルド/起動/インストール時に自動で作り直される」もの。
# アプリ稼働中に消すと不具合が出うるキャッシュは、そのアプリが起動中ならスキップする。
set -u

DRY_RUN=0
[[ "${1:-}" == "--dry-run" || "${1:-}" == "-n" ]] && DRY_RUN=1

free_gb() { df -g /System/Volumes/Data | awk 'NR==2{print $4}'; }
size_of() { du -sh "$1" 2>/dev/null | cut -f1; }
running() { pgrep -xq "$1"; }

BEFORE=$(free_gb)

# パスを削除（中身ごと）。存在しなければ何もしない
remove_path() {
  local p="$1"
  [[ -e "$p" ]] || return 0
  printf '  %-8s %s\n' "$(size_of "$p")" "$p"
  (( DRY_RUN )) || rm -rf "$p"
}

# ディレクトリの中身だけ削除（ディレクトリ自体は残す）
empty_dir() {
  local d="$1"
  [[ -d "$d" ]] || return 0
  printf '  %-8s %s/*\n' "$(size_of "$d")" "$d"
  (( DRY_RUN )) || find "$d" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
}

# コマンドが存在すれば実行（dry-run 時は表示のみ）
run_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "  (skip: $1 が見つからない)"; return 0; }
  echo "  \$ $*"
  (( DRY_RUN )) || "$@"
}

echo "== Xcode =="
if running Xcode; then
  echo "  (skip: Xcode 起動中)"
else
  empty_dir "$HOME/Library/Developer/Xcode/DerivedData"
  remove_path "$HOME/Library/Developer/Xcode/DocumentationCache"
fi
echo "  利用不可になったシミュレータデバイス"
run_cmd xcrun simctl delete unavailable

echo "== 開発ツールのキャッシュ =="
remove_path "$HOME/Library/Caches/org.swift.swiftpm"
remove_path "$HOME/Library/Caches/pip"
remove_path "$HOME/Library/Caches/com.apple.python"
remove_path "$HOME/Library/Caches/vscode-cpptools"
remove_path "$HOME/Library/Caches/pnpm"
remove_path "$HOME/Library/Caches/ms-playwright"   # 使う時に `npx playwright install` で再取得
run_cmd brew cleanup --prune=all 2>/dev/null  # "Skipping ... not installed" 警告は抑制
if [[ -x "$HOME/miniconda3/bin/conda" ]]; then
  echo "  \$ conda clean -a -y"
  (( DRY_RUN )) || "$HOME/miniconda3/bin/conda" clean -a -y >/dev/null
fi

echo "== JS / Python ツールのキャッシュ =="
if [[ -d "$HOME/.npm/_cacache" ]]; then
  printf '  %-8s %s\n' "$(size_of "$HOME/.npm/_cacache")" "$HOME/.npm/_cacache"
  (( DRY_RUN )) || npm cache clean --force 2>/dev/null
fi
run_cmd pnpm store prune
remove_path "$HOME/.cache/pyright-python"

echo "== 実機インストール差分・古いログ =="
empty_dir "$HOME/Library/Containers/com.apple.CoreDevice.CoreDeviceService/Data/Library/Caches/AppInstallationBinaryDeltas"
# 7 日より古いログファイルだけ消す
for d in CoreSimulator CreativeCloud Adobe OneDrive NGL; do
  dir="$HOME/Library/Logs/$d"
  [[ -d "$dir" ]] || continue
  kb=$(find "$dir" -type f -mtime +7 -print0 | xargs -0 du -ck 2>/dev/null | tail -1 | cut -f1)
  printf '  %-8s %s (7日より古いファイル)\n' "$(( ${kb:-0} / 1024 ))M" "$dir"
  (( DRY_RUN )) || find "$dir" -type f -mtime +7 -delete
done

echo "== Codex の旧バージョン（current が指すもの以外）=="
for pkg in "$HOME"/.codex/packages/*/; do
  cur=$(readlink "${pkg}current" 2>/dev/null) || continue
  for rel in "${pkg}releases"/*; do
    [[ -e "$rel" && "$(basename "$rel")" != "$(basename "$cur")" ]] && remove_path "$rel"
  done
done

echo "== アプリのキャッシュ（起動中のアプリはスキップ）=="
clean_app_cache() {
  local proc="$1"; shift
  if running "$proc"; then echo "  (skip: $proc 起動中)"; return; fi
  for p in "$@"; do remove_path "$p"; done
}
clean_app_cache "Google Chrome" "$HOME/Library/Caches/Google"
clean_app_cache "Brave Browser" "$HOME/Library/Caches/BraveSoftware" "$HOME/Library/Caches/com.brave.Browser"
clean_app_cache "Spotify"       "$HOME/Library/Caches/com.spotify.client"

AFTER=$(free_gb)
echo
if (( DRY_RUN )); then
  echo "dry-run のため何も削除していません（現在の空き: ${BEFORE}GB）"
else
  echo "空き容量: ${BEFORE}GB -> ${AFTER}GB"
fi
