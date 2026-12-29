# グローバル運用ルール
## 出力言語
日本語で必ず回答する
- 仕組み（2026-10-16）: `~/.claude/settings.json` の `"language": "japanese"` と、最後の報告が英語なら書き直させる Stop hook `~/.claude/hooks/japanese-final-guard.py`（対話セッションのみ。テスト `bash ~/.claude/hooks/tests/japanese-final-guard.test.sh`、効果の集計 `python3 -I ~/.claude/hooks/lang-scan.py <out.json>`）

## 指示の読み方（音声入力前提）

- 指示は音声入力由来の誤変換を含みうる（例:「1期の1ブランチ」=1機能1ブランチ、「グリルミ」=grill-me）。文脈から本来の語を復元して読む。
- 読み替えで意図が変わりうる箇所は、応答の冒頭で「〜と解釈しました」と 1 行で明示してから進める（確認待ちで止まらない）。

## 成果物の既定形式

- 分析・可視化・レビュー・テスト内容の提示は Jupyter notebook ではなく、再実行可能なスクリプトから生成した png 埋め込みの自己完結単一 HTML（外部 CDN 非依存・オフライン閲覧可）を既定にする。
- 利用者に見せる成果物（HTML・PDF・画像）ができたら、`open <ファイル>` で開く（ssh 先でも手元の Mac で開く）。途中の版や確認用のものは開かない。
- 概念的な質問（「そもそも〜とは」）には、数式・各パラメタの意味・手計算できる規模の数値例を含む解説品質で応える。

## PR・issue に画像や動画を見せるとき

commit やブランチに入れず、`gh pr comment <番号> --attach <file>`（`gh pr create`・`gh issue comment` なども同じ）で上げる。上げる前に画像を開き、秘密や個人の情報が写っていないか確かめる。

## 長い作業の台帳（要約で忘れないため）

要約をまたぎそうな長い作業では、進み具合・決めたこと・禁止・次の一手を 1 つのファイル（台帳）に書き、始めに `python3 ~/.claude/hooks/session-ledger.py use <台帳のパス>` で登録する。要約の直後と再開のときに、中身が自動で文脈に入る。

- 台帳の**冒頭**に「いまの作業・次の一手・禁止」を置き、変わるたびに書き換える（長い台帳は、冒頭の約 4,000 字と末尾だけが入る）。
- 台帳は 8,000 字までを目安に短く保つ。済んだ分は別のファイルへ移す。「途中を省いた」と出たら、全文は読まず、要る所だけ検索して読み、短くする。
- 会話を分岐しても、元の会話の登録を引き継ぐ。分岐した側で別の作業をするなら、別の台帳を `use` で登録する。
- 終わったら `session-ledger.py off`。確かめるときは `show`。
- 登録が無い会話では、代わりに利用者の直近の発言が原文のまま入る。

@RTK.md

## この設定の置き場所

`~/.claude` の CLAUDE.md・statusline.sh・hooks・一部の skills は、dotfiles（`~/dotfiles/claude/.claude/`）へのリンク。Claude の編集ツールはリンクには書き込めないので、直すときはリンク先の `~/dotfiles/claude/.claude/...` を編集し、dotfiles で commit する。`settings.json` はリンクではない（dotfiles の `scripts/claude-settings.py` が自分の分を書き足す）。
