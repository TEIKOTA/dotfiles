#!/bin/bash
# macOS 本体の設定のうち、既定から変えているものだけを入れる（何度流しても同じ結果）。
# 項目を足すとき: 設定アプリで変えてから `defaults read <ドメイン> <キー>` で値を確かめて、ここに書く。
set -euo pipefail

# 入力
defaults write -g com.apple.swipescrolldirection -bool false       # スクロールの向き: ナチュラルにしない
defaults write -g com.apple.trackpad.scaling -float 0.875          # トラックパッドの速さ
defaults write -g com.apple.mouse.scaling -float 3                 # マウスの速さ
defaults write -g NSAutomaticCapitalizationEnabled -bool false     # 文頭を自動で大文字にしない
defaults write com.apple.HIToolbox AppleFnUsageType -int 0         # 🌐 キーを押しても何もしない

# Dock
defaults write com.apple.dock tilesize -int 31
defaults write com.apple.dock magnification -bool true             # マウスを乗せると拡大する
defaults write com.apple.dock largesize -int 80
defaults write com.apple.dock show-recents -bool false             # 最近使ったアプリを出さない

# Finder
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv  # リスト表示

killall Dock Finder 2>/dev/null || true
echo "macOS の設定を入れた（スクロールの向きと速さは、ログインし直すと効く）"
