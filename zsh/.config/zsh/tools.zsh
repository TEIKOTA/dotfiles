# 外部ツールの初期化

# conda（研究用の環境。miniconda を入れた Mac だけで読む）
# 当面残す。研究用リポジトリでは Python の仮想環境としてしか使っておらず uv で置き換えられるので、やめるかは今後検討
if [[ -x "$HOME/miniconda3/bin/conda" ]]; then
  __conda_setup="$("$HOME/miniconda3/bin/conda" 'shell.zsh' 'hook' 2>/dev/null)"
  if [[ $? -eq 0 ]]; then
    eval "$__conda_setup"
  elif [[ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]]; then
    . "$HOME/miniconda3/etc/profile.d/conda.sh"
  else
    export PATH="$HOME/miniconda3/bin:$PATH"
  fi
  unset __conda_setup
fi

# zoxide: cd でも z でも履歴から賢く移動する（実在するパス・cd - ・cd -2 などは普通の cd と同じ動き）
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh --cmd cd)"
  alias z=cd zi=cdi
fi

# pnpm でグローバルに入れたコマンド
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# herdr: Claude Code に画像の縮小版を出させる。Claude Code は端末の名前で対応を判断し、herdr の中では Ghostty だと分からない。
# herdr は画像の命令を Ghostty へ通すので、強制してよい。通せない端末では四角が並ぶため、herdr の中だけに限る
[[ $HERDR_ENV == 1 ]] && export CLAUDE_CODE_FORCE_TERMINAL_IMAGES=1
# 取り消し線も同じ理由（無いと ~~ が記号のまま出る）
[[ $HERDR_ENV == 1 ]] && export CLAUDE_CODE_FORCE_STRIKETHROUGH=1

# Claude Code の色（自動）は、起動時に端末へ背景の色を聞いて決め、返事が無いと暗い画面用になる。herdr が画面を開く前に
# 会話を戻したとき（Mac の再起動の後など）は返事が無いので、そのときだけ使う手がかりとして「明るい背景」を渡す
[[ $HERDR_ENV == 1 ]] && export COLORFGBG="0;15"

# herdr: タブの名前を「[番号] プロジェクト名」にする。
# 番号は並び順（⌘1〜⌘9 で移るときの番号）。プロジェクト名は git のリポジトリ名（git の外ならフォルダ名、ホームなら ~）。
# フォルダを移ったとき（chpwd）に、このタブの名前を今のプロジェクト名にする。書き換えるのは、名前が番号のままか、
# このシェルが前に付けた名前のときだけ。手で付けた名前（Ctrl+Q → Shift+T）や、同じタブの別のペインが付けた名前は残す。
# タブを閉じた・動かした・名前を変えたときの番号の付け直しは、herdr のプラグイン（plugins/tab-numbers）がその場で行う。
# 中身は同じ sync.zsh（herdr tab list / rename、1 回数 ms）。
if [[ -n $HERDR_TAB_ID ]] && (( $+commands[herdr] )) && [[ -r ~/.config/herdr/plugins/tab-numbers/sync.zsh ]]; then
  typeset -g _herdr_tab_label=""
  _herdr_tab_autoname() {
    local root name
    root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$PWD
    if [[ $root == $HOME ]]; then name="~"; else name=${root:t}; fi
    _herdr_tab_label=$(zsh -f ~/.config/herdr/plugins/tab-numbers/sync.zsh $HERDR_TAB_ID $name "$_herdr_tab_label")
  }
  autoload -Uz add-zsh-hook
  add-zsh-hook chpwd _herdr_tab_autoname
  _herdr_tab_autoname
fi
