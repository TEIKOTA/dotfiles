#!/bin/bash
# Finder でテキストやコードをダブルクリックしたとき、Ghostty の中の nvim で開くようにする。
#   1. ファイルを受け取って scripts/nvim-open.zsh に渡すだけのアプリ「Neovim で開く」を ~/Applications に作る
#   2. 下の拡張子の既定のアプリをそれにする
# Ghostty を直接割り当てないのは、.sh などが開かれずに実行されてしまうため。何度実行してもよい。
set -euo pipefail
EXTS="txt md json toml yaml csv css c h py js jsx ts tsx lua sh zsh"

here="$(cd "$(dirname "$0")" && pwd)"
app="$HOME/Applications/Neovim で開く.app"
mkdir -p "$HOME/Applications"
rm -rf "$app"
osacompile -o "$app" - <<EOF
on open theFiles
  set args to ""
  repeat with f in theFiles
    set args to args & " " & quoted form of POSIX path of f
  end repeat
  do shell script quoted form of "$here/nvim-open.zsh" & args
end open
on run
  do shell script "open -a Ghostty"
end run
EOF
plist="$app/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string local.dotfiles.nvim-open "$plist"
plutil -replace LSUIElement -bool true "$plist" # Dock に出さない
plutil -replace CFBundleDocumentTypes -json \
  '[{"CFBundleTypeName":"Text","CFBundleTypeRole":"Editor","LSHandlerRank":"Alternate","LSItemContentTypes":["public.text","public.data"]}]' "$plist"
# .jsx は macOS に種類の登録が無く、既定のアプリを決められないので、ここで登録する
plutil -replace UTImportedTypeDeclarations -json \
  '[{"UTTypeIdentifier":"local.dotfiles.jsx","UTTypeConformsTo":["public.source-code"],"UTTypeTagSpecification":{"public.filename-extension":["jsx"]}}]' "$plist"
codesign --force --sign - "$app" 2>/dev/null
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"

# shellcheck disable=SC2086
swift - "$app" $EXTS <<'EOF'
import AppKit
import UniformTypeIdentifiers
let app = URL(fileURLWithPath: CommandLine.arguments[1])
var failed = false
for ext in CommandLine.arguments.dropFirst(2) {
  guard let type = UTType(filenameExtension: ext) else { print("  ✗ \(ext): 種類が分からない"); failed = true; continue }
  // 完了を待たないと、切り替わる前にこのプログラムが終わってしまう
  let error: Error? = await withCheckedContinuation { done in
    NSWorkspace.shared.setDefaultApplication(at: app, toOpen: type) { done.resume(returning: $0) }
  }
  // 反映が少し遅れることがあるので、最大 5 秒待って読み直す
  var now: String?
  for _ in 0..<25 {
    now = NSWorkspace.shared.urlForApplication(toOpen: type)?.lastPathComponent
    if now == app.lastPathComponent || error != nil { break }
    try? await Task.sleep(nanoseconds: 200_000_000)
  }
  let ok = now == app.lastPathComponent
  if !ok { failed = true }
  print("  \(ok ? "✓" : "✗") \(ext)\(ok ? "" : ": \(error?.localizedDescription ?? "今は \(now ?? "なし")")")")
}
exit(failed ? 1 : 0)
EOF
