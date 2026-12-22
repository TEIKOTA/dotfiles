#!/usr/bin/env bash
# PR がマージ済みで、手元に未保存の変更が無い git worktree だけを削除する。
#   ~/clean-worktrees.sh            実行（削除する）
#   ~/clean-worktrees.sh --dry-run  削除対象を表示のみ
# 削除条件（すべて満たすものだけ）:
#   - ブランチに checkout されている（detached HEAD は対象外）
#   - git status --porcelain が空（未コミット変更・未追跡ファイルが無い。ignored は可）
#   - GitHub 上でそのブランチの PR が MERGED
#   - worktree の HEAD が、マージされた PR の最終コミットと一致（マージ後の追加コミットが無い）
# ブランチ自体は削除しない（git worktree remove のみ）。
# sh で呼ばれても bash で動き直す（process substitution を使うため。`sh clean-worktrees.sh` が 45 行目で構文エラーになった。2026-10-27）
# macOS の /bin/sh は bash 3.2 の POSIX mode（BASH_VERSION は入る）なので、posix option でも判定する
if [ -z "${BASH_VERSION:-}" ] || (shopt -q -o posix 2>/dev/null); then exec bash "$0" "$@"; fi
set -u

DRY_RUN=0
[[ "${1:-}" == "--dry-run" || "${1:-}" == "-n" ]] && DRY_RUN=1

command -v gh >/dev/null || { echo "gh が必要です"; exit 1; }

removed=0; freed_kb=0

# いずれかのプロセスが cwd にしている worktree は使用中とみなしてスキップする
in_use=$(lsof -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')
is_in_use() { grep -qF -e "$1" <<<"$in_use"; }

# ~ 直下〜2 階層下にあるメインリポジトリを列挙
while IFS= read -r gitdir; do
  repo=$(dirname "$gitdir")
  while IFS= read -r wt; do
    [[ "$wt" == "$repo" || ! -d "$wt" ]] && continue
    is_in_use "$wt" && { echo "  (skip: 使用中 ${wt#$HOME/})"; continue; }
    br=$(git -C "$wt" branch --show-current 2>/dev/null)
    [[ -z "$br" ]] && continue
    [[ -n "$(git -C "$wt" status --porcelain 2>/dev/null)" ]] && continue
    pr=$(cd "$wt" && gh pr list --head "$br" --state merged --json number,headRefOid \
           -q '.[0] | "\(.number) \(.headRefOid)"' 2>/dev/null)
    [[ -z "$pr" || "$pr" == "null null" ]] && continue
    num=${pr%% *}; head_oid=${pr##* }
    [[ "$(git -C "$wt" rev-parse HEAD)" == "$head_oid" ]] || continue

    kb=$(du -sk "$wt" 2>/dev/null | cut -f1)
    printf '  %6sM  PR#%-5s %s\n' "$((kb / 1024))" "$num" "${wt#$HOME/}"
    if (( ! DRY_RUN )); then
      git -C "$repo" worktree remove "$wt" || continue
    fi
    removed=$((removed + 1)); freed_kb=$((freed_kb + kb))
  done < <(git -C "$repo" worktree list --porcelain | sed -n 's/^worktree //p')
  (( DRY_RUN )) || git -C "$repo" worktree prune
done < <(find "$HOME" -mindepth 2 -maxdepth 3 -name .git -type d \
           -not -path "$HOME/Library/*" -not -path "$HOME/.*" 2>/dev/null)

echo
label=$([[ $DRY_RUN == 1 ]] && echo "削除予定" || echo "削除")
echo "${label}: ${removed} 個 / 約 $((freed_kb / 1024))MB"
