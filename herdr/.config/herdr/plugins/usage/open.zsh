# prefix+u から呼ばれ、popup を開くだけ
herdr="${HERDR_BIN_PATH:-herdr}"
exec "$herdr" plugin pane open --plugin dotfiles.usage --entrypoint limits >/dev/null
