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
defaults write -g NSAutomaticPeriodSubstitutionEnabled -bool false # 空白 2 回をピリオドに変えない
defaults write -g KeyRepeat -int 2                                 # 押し続けたときの連続入力を速く（設定アプリの最速）
defaults write -g InitialKeyRepeat -int 15                         # 連続入力が始まるまでを短く（設定アプリの最短）
defaults write -g ApplePressAndHoldEnabled -bool false             # 長押しでアクセント記号を出さず、連続入力にする

# Dock とスペース
defaults write com.apple.dock tilesize -int 31
defaults write com.apple.dock magnification -bool true             # マウスを乗せると拡大する
defaults write com.apple.dock largesize -int 80
defaults write com.apple.dock show-recents -bool false             # 最近使ったアプリを出さない
defaults write com.apple.dock mru-spaces -bool false               # 操作スペースを使った順に並べ替えない

# Finder
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv  # リスト表示
defaults write -g AppleShowAllExtensions -bool true                # 拡張子を常に表示する
defaults write com.apple.finder ShowPathbar -bool true             # 下にフォルダの場所を出す
defaults write com.apple.finder FXDefaultSearchScope -string SCcf  # 検索は今のフォルダから

killall Dock Finder 2>/dev/null || true
echo "macOS の設定を入れた（スクロールの向きと速さ、キーの連続入力は、ログインし直すと効く）"
