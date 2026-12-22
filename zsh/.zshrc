# 対話シェルの設定。中身は ~/.config/zsh/ に用途ごとに分けている
for f in ~/.config/zsh/{tools,functions}.zsh; do
  [[ -r $f ]] && source "$f"
done
unset f

# 端末ごとの追加（gitignore 済み。例は ~/dotfiles/examples/zshrc.local.example）
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
