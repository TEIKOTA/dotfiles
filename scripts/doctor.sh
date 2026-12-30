#!/bin/bash
# dotfiles の状態を点検する（何も変えない）
#   - 各パッケージのリンクが張られているか（未リンク・別物とぶつかっている を表示）
#   - ホームにある dotfiles へのリンクが切れていないか
#   - 秘密情報が紛れ込んでいないか（gitleaks: 作業ツリーと全履歴）
#   - pre-commit フックが有効か
#   - herdr のプラグイン（タブ番号の付け直し）が登録されているか
set -uo pipefail

DOTFILES="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=packages.sh
. "$DOTFILES/scripts/packages.sh"
problems=0
warn() { echo "  ✗ $*"; problems=$((problems + 1)); }
ok() { echo "  ✓ $*"; }

echo "== リンク"
for pkg in $PACKAGES; do
  fold="$(fold_dir "$pkg")"
  if [ -n "$fold" ]; then
    t="$HOME/$fold"
    if [ -L "$t" ] && [ "$(cd "$t" && pwd -P)" = "$(cd "$DOTFILES/$pkg/$fold" && pwd -P)" ]; then
      ok "$pkg (~/$fold)"
    elif [ -e "$t" ]; then
      warn "$pkg: ~/$fold が dotfiles 以外の実体（scripts/link.sh $pkg で退避してリンクする）"
    else
      warn "$pkg: 未リンク"
    fi
    continue
  fi
  missing=0
  other=0
  while IFS= read -r rel; do
    t="$HOME/$rel"
    if [ -L "$t" ] && [ "$(cd "$(dirname "$t")" && cd "$(dirname "$(readlink "$t")")" 2>/dev/null && pwd -P)/$(basename "$rel")" = "$(cd "$DOTFILES/$pkg/$(dirname "$rel")" && pwd -P)/$(basename "$rel")" ]; then
      :
    elif [ -e "$t" ]; then
      other=$((other + 1))
    else
      missing=$((missing + 1))
    fi
  done < <(cd "$DOTFILES/$pkg" && find . -type f | sed 's#^\./##')
  if [ $missing -eq 0 ] && [ $other -eq 0 ]; then
    ok "$pkg"
  else
    warn "$pkg: 未リンク $missing 個・別物とぶつかっている $other 個"
  fi
done

echo "== 切れたリンク（ホーム直下と ~/.config、~/.ssh）"
# （bash 3.2 は $( ) の中の case 文を正しく解釈できないので、ループは関数にして外に出す）
broken_links() {
  find "$HOME" "$HOME/.config" "$HOME/.ssh" -maxdepth 3 -type l ! -exec test -e {} \; -print 2>/dev/null |
    while IFS= read -r l; do
      case "$(readlink "$l")" in *dotfiles*) echo "$l" ;; esac
    done
}
broken="$(broken_links)"
if [ -n "$broken" ]; then
  while IFS= read -r l; do warn "切れている: $l"; done <<EOT
$broken
EOT
else
  ok "dotfiles への切れたリンクなし"
fi

echo "== 秘密情報（gitleaks）"
if command -v gitleaks >/dev/null 2>&1; then
  if gitleaks dir "$DOTFILES" --redact --no-banner --log-level warn >/dev/null 2>&1 &&
    gitleaks git "$DOTFILES" --redact --no-banner --log-level warn >/dev/null 2>&1; then
    ok "作業ツリー・全履歴とも検出なし"
  else
    warn "gitleaks が検出した: gitleaks dir $DOTFILES --redact で確認"
  fi
else
  warn "gitleaks がない（brew install gitleaks）"
fi

echo "== pre-commit フック"
if [ "$(git -C "$DOTFILES" config core.hooksPath)" = ".githooks" ]; then
  ok "core.hooksPath = .githooks"
else
  warn "無効: git -C $DOTFILES config core.hooksPath .githooks"
fi

echo "== herdr のプラグイン"
if ! command -v herdr >/dev/null 2>&1; then
  ok "herdr がない（入れたら確認する）"
else
  for p in tab-numbers usage links; do
    if grep -q "\"plugin_id\": \"dotfiles.$p\"" "$HOME/.config/herdr/plugins.json" 2>/dev/null; then
      ok "dotfiles.$p"
    else
      warn "プラグイン $p が未登録: herdr plugin link ~/.config/herdr/plugins/$p"
    fi
  done
  if [ -e "$HOME/.config/herdr/sound-now/done.mp3" ]; then
    ok "効果音"
  else
    warn "効果音のリンクがない: ~/.config/herdr/sound.zsh init"
  fi
fi

echo "== Claude Code の設定"
if echo " $PACKAGES " | grep -q " claude "; then
  # ~/.claude がフォルダごとリンクだと、記録やログイン情報が dotfiles の中に書かれる
  for d in .claude .claude/hooks .claude/skills; do
    if [ -L "$HOME/$d" ]; then warn "~/$d がリンクになっている（実フォルダにする）"; else ok "~/$d は実フォルダ"; fi
  done
fi

echo "== lopen の受け取り役"
if ! echo " $PACKAGES " | grep -q " lopen-receiver "; then
  ok "このマシンでは使わない（packages.local）"
elif [ -S "$HOME/.local/state/lopen/lopen.sock" ] && launchctl print "gui/$(id -u)/dotfiles.lopen-receiver" >/dev/null 2>&1; then
  ok "動いている"
else
  warn "動いていない: launchctl bootstrap gui/\$(id -u) ~/Library/LaunchAgents/dotfiles.lopen-receiver.plist（記録は /tmp/lopen-receiver.log）"
fi

echo
if [ $problems -eq 0 ]; then echo "問題なし"; else echo "問題 $problems 件"; fi
exit $((problems > 0))
