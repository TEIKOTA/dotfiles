#!/bin/bash
# stow パッケージをホームに張る。張る前に、ぶつかる既存ファイルを ~/.dotfiles-backup/<日時>/ へ退避する。
# 退避は「移動」なので元のファイルは消えない（戻すときは unlink してから退避先から戻す）。
#
#   scripts/link.sh --dry-run [pkg...]   何が退避され、どこにリンクが張られるかを表示するだけ（何も変えない）
#   scripts/link.sh [pkg...]             実際に退避してリンクを張る
#   scripts/link.sh --unlink pkg...      リンクを外す（stow -D）。退避したファイルは戻さない
#
# pkg を省略すると全パッケージ。macOS 標準の bash 3.2 でも動くように書いている。
set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=packages.sh
. "$DOTFILES/scripts/packages.sh"

mode=link
case "${1:-}" in
  --dry-run) mode=dry; shift ;;
  --unlink) mode=unlink; shift ;;
esac
[ $# -eq 0 ] && set -- $PACKAGES

command -v stow >/dev/null 2>&1 || { echo "stow がありません: brew install stow" >&2; exit 1; }

BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# stow は、リンク先にまだ無いフォルダをフォルダごとリンクにする（tree folding）。
# 新しい Mac で ~/.ssh や ~/.config/ghostty がフォルダごと dotfiles を指すと、後から作られる鍵や *.local が
# リポジトリの中に書き込まれてしまうので、ディレクトリごとリンクするパッケージ（fold_dir）以外は --no-folding にする。
# ディレクトリごとリンクするパッケージは、親フォルダを先に作り、その 1 段だけがリンクになるようにする。
stow_opts() {
  if [ -n "$(fold_dir "$1")" ]; then echo ""; else echo "--no-folding"; fi
}
prepare_parents() { # $1 = 作る先のルート（$HOME かドライラン用の一時フォルダ）、$2 = パッケージ
  fold="$(fold_dir "$2")"
  [ -n "$fold" ] && mkdir -p "$1/$(dirname "$fold")"
  if [ "$2" = ssh ]; then mkdir -p "$1/.ssh" && chmod 700 "$1/.ssh"; fi
  return 0
}

# $1 が dotfiles を指すリンクなら 0
points_into_dotfiles() {
  [ -L "$1" ] || return 1
  case "$(cd "$(dirname "$1")" && readlink "$(basename "$1")")" in
    "$DOTFILES"/* | ../*dotfiles/* | *dotfiles/*) return 0 ;;
  esac
  return 1
}

# ぶつかる既存のもの（実ファイル・実ディレクトリ・dotfiles 以外を指すリンク）を列挙する
conflicts() {
  pkg=$1
  fold="$(fold_dir "$pkg")"
  if [ -n "$fold" ]; then
    # ディレクトリごとリンクするパッケージは、その実ディレクトリ自体が衝突
    t="$HOME/$fold"
    if [ -e "$t" ] || [ -L "$t" ]; then
      points_into_dotfiles "$t" || echo "$fold"
    fi
    return
  fi
  (cd "$DOTFILES/$pkg" && find . -type f -o -type l) | sed 's#^\./##' | while IFS= read -r rel; do
    t="$HOME/$rel"
    if [ -e "$t" ] || [ -L "$t" ]; then
      points_into_dotfiles "$t" || echo "$rel"
    fi
  done
}

for pkg in "$@"; do
  [ -d "$DOTFILES/$pkg" ] || { echo "パッケージがありません: $pkg" >&2; exit 1; }
  echo "== $pkg"
  if [ "$mode" = unlink ]; then
    stow -d "$DOTFILES" -t "$HOME" $(stow_opts "$pkg") -D -v "$pkg"
    continue
  fi
  list="$(conflicts "$pkg")"
  if [ -n "$list" ]; then
    echo "$list" | while IFS= read -r rel; do
      if [ "$mode" = dry ]; then
        echo "  退避する: ~/$rel → ${BACKUP/#$HOME/~}/$rel"
      else
        mkdir -p "$BACKUP/$(dirname "$rel")"
        mv "$HOME/$rel" "$BACKUP/$rel"
        echo "  退避した: ~/$rel → ${BACKUP/#$HOME/~}/$rel"
      fi
    done
  fi
  if [ "$mode" = dry ]; then
    # 退避した後の状態で張られるリンクを見せる: ホームの「既にある実ディレクトリ」だけを一時フォルダに再現し、
    # そこへ stow -n する（ファイルは作らないので衝突は出ない。ディレクトリごとリンクされるかどうかも本番と同じになる）
    sim="$(mktemp -d)"
    fold="$(fold_dir "$pkg")"
    (cd "$DOTFILES/$pkg" && find . -mindepth 1 -type d) | sed 's#^\./##' | while IFS= read -r d; do
      [ -n "$fold" ] && case "$d" in "$fold" | "$fold"/*) continue ;; esac
      if [ -d "$HOME/$d" ] && [ ! -L "$HOME/$d" ]; then mkdir -p "$sim/$d"; fi
    done
    prepare_parents "$sim" "$pkg"
    stow -d "$DOTFILES" -t "$sim" $(stow_opts "$pkg") -n -v "$pkg" 2>&1 | grep -v 'simulation mode' | sed 's/^/  /' || true
    rm -rf "$sim"
  else
    prepare_parents "$HOME" "$pkg"
    stow -d "$DOTFILES" -t "$HOME" $(stow_opts "$pkg") -v "$pkg" 2>&1 | sed 's/^/  /'
  fi
done

if [ "$mode" = link ] && [ -d "$BACKUP" ]; then
  echo "退避先: $BACKUP"
fi
