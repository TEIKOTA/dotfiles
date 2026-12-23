# すべての zsh で最初に読む
# 行の編集は emacs 風（Ctrl+A / Ctrl+E など）。EDITOR=nvim だと zsh が vi 風を選ぶので、はっきり指定する。
# .zshrc では遅い: その前に /etc/zshrc が Delete・Home・End などを割り当てるので、切り替えると消えてしまう
if [[ -o interactive ]]; then bindkey -e; fi
