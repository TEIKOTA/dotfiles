#!/usr/bin/env bash
#
# PostToolUse (matcher: "Bash") hook.
#
# 区切りマーカーに「置いた時点の文脈使用率」をスタンプする。
# guard-auto-compact.sh (PreCompact) が、その値と現在の使用率を比べて
# 「置いた区切りのままか / 別の作業が進んだか」を判定する。
#
# 2 つの仕事をする:
#   1. `git commit` の成功直後を「区切り」とみなし、session-scoped マーカー
#      ~/.claude/tmp/compact-ok-<session_id> を使用率つきで書く。
#      session-scoped にする理由: 同一プロジェクトで並行する別セッションに
#      マーカーを横取りされない/横取りしないため。
#   2. 手動で置かれた空の .compact-ok(cwd / git toplevel / worktree の main
#      repo root)を見つけたら、そこへ現在の使用率をスタンプする。
#      素の `touch .compact-ok` は中身が空で「いつ置いたか」しか分からず、
#      guard 側では短い TTL しか適用できないため。
#
# commit の誤検知を避けるため、コマンド文字列の粗い一致に加えて
# 「cwd のリポジトリの HEAD が直近 90 秒以内に作られた」ことを確認する。
#
# 使用率は statusline.sh が ~/.claude/tmp/compact-pct-<session_id> に書き出す。
# まだ書かれていなければスタンプせず、guard 側の短い TTL に委ねる。
set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"

session_id="$(jq -r '.session_id // ""' <<<"$input" 2>/dev/null || echo "")"
cwd="$(jq -r '.cwd // ""' <<<"$input" 2>/dev/null || echo "")"
cmd="$(jq -r '.tool_input.command // ""' <<<"$input" 2>/dev/null || echo "")"

if [ -z "$session_id" ] || [ -z "$cwd" ]; then
  exit 0
fi

# --- 現在の使用率(整数)。取れなければスタンプしない ---
cur_pct=""
pct_file="$HOME/.claude/tmp/compact-pct-$session_id"
if [ -f "$pct_file" ]; then
  raw="$(cat "$pct_file" 2>/dev/null || echo "")"
  raw="${raw%%.*}"
  if [[ "$raw" =~ ^[0-9]+$ ]]; then
    cur_pct="$raw"
  fi
fi

# --- 1. git commit 直後の session-scoped マーカー ---
case "$cmd" in
  *git*commit*)
    last_commit="$(git -C "$cwd" log -1 --format=%ct 2>/dev/null || echo 0)"
    if [[ "$last_commit" =~ ^[0-9]+$ ]]; then
      now="$(date +%s)"
      if [ $(( now - last_commit )) -le 90 ]; then
        mkdir -p "$HOME/.claude/tmp" 2>/dev/null || exit 0
        marker="$HOME/.claude/tmp/compact-ok-$session_id"
        if [ -n "$cur_pct" ]; then
          printf '%s\n' "$cur_pct" > "$marker" 2>/dev/null || true
        else
          touch "$marker" 2>/dev/null || true
        fi
      fi
    fi
    ;;
esac

# --- 2. 手動で置かれた空の .compact-ok に使用率をスタンプ ---
if [ -n "$cur_pct" ]; then
  marker_dirs=("$cwd")

  toplevel="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || true)"
  if [ -n "$toplevel" ] && [ "$toplevel" != "$cwd" ]; then
    marker_dirs+=("$toplevel")
  fi

  common_dir="$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  case "$common_dir" in
    */.git)
      main_root="${common_dir%/.git}"
      if [ -n "$main_root" ] && [ "$main_root" != "$cwd" ] && [ "$main_root" != "${toplevel:-}" ]; then
        marker_dirs+=("$main_root")
      fi
      ;;
  esac

  for dir in "${marker_dirs[@]}"; do
    marker="$dir/.compact-ok"
    # 空のときだけ書く。既にスタンプ済みなら上書きしない
    # (上書きすると「置いた時点」がずれ、判定の意味が失われる)。
    # 2 行目にセッション ID を併記する: 使用率はセッションごとの物差しなので、
    # guard 側は同一セッションのときだけ乖離判定に使い、別セッションが置いた
    # スタンプは短 TTL 扱いへフォールバックする(並行セッション対策)。
    if [ -f "$marker" ] && [ ! -s "$marker" ]; then
      printf '%s\n%s\n' "$cur_pct" "$session_id" > "$marker" 2>/dev/null || true
    fi
  done
fi

exit 0
