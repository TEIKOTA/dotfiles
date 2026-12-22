# clipimg <画像>: 画像ファイルをクリップボードに（画像として）コピーする
clipimg() {
  swift -e '
import AppKit

guard CommandLine.arguments.count > 1 else {
    fputs("usage: clipimg <image>\n", stderr)
    exit(1)
}

let path = CommandLine.arguments[1]

guard let image = NSImage(contentsOfFile: path) else {
    fputs("画像を読み込めません: \(path)\n", stderr)
    exit(1)
}

let pb = NSPasteboard.general
pb.clearContents()
pb.writeObjects([image])
' "$1"
}
