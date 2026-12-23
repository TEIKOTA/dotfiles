# 対話シェルの設定。中身は ~/.config/zsh/ に用途ごとに分けている
# 行の編集は emacs 風（Ctrl+A / Ctrl+E など）。EDITOR=nvim だと zsh が vi 風に切り替えてしまうので、はっきり指定する
bindkey -e

for f in ~/.config/zsh/{tools,functions}.zsh; do
  [[ -r $f ]] && source "$f"
done
unset f

# 端末ごとの追加（gitignore 済み。例は ~/dotfiles/examples/zshrc.local.example）
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
