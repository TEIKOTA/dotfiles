# グローバル運用ルール
## 出力言語
日本語で必ず回答する
- 仕組み（2026-10-16）: `~/.claude/settings.json` の `"language": "japanese"` と、最後の報告が英語なら書き直させる Stop hook `~/.claude/hooks/japanese-final-guard.py`（対話セッションのみ。テスト `bash ~/.claude/hooks/tests/japanese-final-guard.test.sh`、効果の集計 `python3 -I ~/.claude/hooks/lang-scan.py <out.json>`）

## 指示の読み方（音声入力前提）

- 指示は音声入力由来の誤変換を含みうる（例:「1期の1ブランチ」=1機能1ブランチ、「グリルミ」=grill-me）。文脈から本来の語を復元して読む。
- 読み替えで意図が変わりうる箇所は、応答の冒頭で「〜と解釈しました」と 1 行で明示してから進める（確認待ちで止まらない）。

## 成果物の既定形式

- 分析・可視化・レビュー・テスト内容の提示は Jupyter notebook ではなく、再実行可能なスクリプトから生成した png 埋め込みの自己完結単一 HTML（外部 CDN 非依存・オフライン閲覧可）を既定にする。
- 概念的な質問（「そもそも〜とは」）には、数式・各パラメタの意味・手計算できる規模の数値例を含む解説品質で応える。

## PR・issue に画像や動画を見せるとき

commit やブランチに入れず、`gh pr comment <番号> --attach <file>`（`gh pr create`・`gh issue comment` なども同じ）で上げる。上げる前に画像を開き、秘密や個人の情報が写っていないか確かめる。

## auto-compact の区切り制御（`.compact-ok` マーカー）

自動の要約（auto-compact）は、作業の区切りでだけ通す。しきい値は 30%（`~/.claude/settings.json` の `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`）で、それを超えると PreCompact hook が区切りの合図を見て、通すか保留するかを決める。

- **話題が切り替わる区切りで、作業中のプロジェクトの直下に `touch .compact-ok` する。** 置いてよいのは、ひとまとまりの作業が終わり、次の作業が今の文脈の細部（読んだファイルの中身、途中の試行、細かい数値）を要らないとき。例: 「A を直す → B を足す」と続いた後、無関係の C に移る前。A→B→C→D のように前の結果を引き継いで続く作業の途中では置かない。
- `git commit` の直後は hook が自動で合図を付けるが、使われるのは使用率 60% 以上のときだけ（続いている作業の途中の commit で要約しないため）。
- 合図は置いた時点の使用率を記録し、そこから 5 ポイント以上進むと失効する（別の作業が進んだとみなす）。使用率の記録が無い合図は 15 分で失効する。失効しても損はない。
- 85% 以上になれば、合図が無くても要約する（上限で失敗させないため）。
- `.compact-ok` は global gitignore 済み。
- 実体: `~/.claude/hooks/guard-auto-compact.sh`（判断。毎回 `~/.claude/tmp/compact-guard.log` に 1 行残す）、`~/.claude/hooks/stamp-compact-ok-marker.sh`（commit 直後の合図と使用率の記録）。テストは `bash ~/.claude/hooks/tests/compact-marker.test.sh`。

## 長い作業の台帳（要約で忘れないため）

要約をまたぎそうな長い作業では、進み具合・決めたこと・禁止・次の一手を 1 つのファイル（台帳）に書き、始めに `python3 ~/.claude/hooks/session-ledger.py use <台帳のパス>` で登録する。要約の直後と再開のときに、中身が自動で文脈に入る。

- 台帳の**冒頭**に「いまの作業・次の一手・禁止」を置き、変わるたびに書き換える（長い台帳は、冒頭の約 4,000 字と末尾だけが入る）。
- 自動で入った文に「途中を省いた」とあれば、作業を続ける前に全文を Read で読む。
- 終わったら `session-ledger.py off`。確かめるときは `show`。

@RTK.md

## この設定の置き場所

`~/.claude` の CLAUDE.md・statusline.sh・hooks・一部の skills は、dotfiles（`~/dotfiles/claude/.claude/`）へのリンク。Claude の編集ツールはリンクには書き込めないので、直すときはリンク先の `~/dotfiles/claude/.claude/...` を編集し、dotfiles で commit する。`settings.json` はリンクではない（dotfiles の `scripts/claude-settings.py` が自分の分を書き足す）。
