# dotfiles

This is my dotfiles.

![ターミナルを開くと、半紙を持った人物が下から飛び上がって右上に収まり、半紙の絵が名画に替わっていく](docs/images/launch.webp)

自分が使っている macOS（Apple Silicon）の環境です。設定ファイルは [GNU Stow](https://www.gnu.org/software/stow/) でホームへリンクし、アプリと CLI は [Brewfile](Brewfile) で入れます。決めたことと理由は [docs/DESIGN.md](docs/DESIGN.md) にあります。

## 使っているもの

| | |
|---|---|
| ターミナル | [Ghostty](https://ghostty.org) + [herdr](https://herdr.dev)（タブ・分割） |
| シェル | zsh, zoxide, fzf |
| エディタ | Neovim（lazy.nvim） |
| Git | lazygit, gh |
| AI エージェント | Claude Code, Codex |
| キーボード・マウス | Karabiner-Elements |
| ウィンドウ | Rectangle, AltTab |
| フォント | UDEV Gothic（端末）, Noto Sans JP（資料） |
| 配色 | GitHub Light / Dark を調整したもの（システムに追従） |

## 主なキー（ターミナル）

| キー | 動き |
|---|---|
| ⌘T / ⌘W | タブを作る / ペインを閉じる |
| ⌘D / ⌘⇧D | 右に分割 / 下に分割 |
| ⌘⌥矢印 | ペインを移る |
| ⌘⇧Enter | ペインを全画面にする |
| ⌃Tab / ⌃⇧Tab | 次 / 前のタブ |
| ⌘1〜9 | タブを番号で選ぶ（いま見ている機械の中） |
| ⌘0 | 手元と ssh 先を行き来する |
| ⌘J | いちばん手が要るエージェント（返事待ち・終わったもの）へ飛ぶ |
| ⌘K / ⌘⇧K | 次 / 前のエージェントへ移る |
| ⌘クリック | リンクをブラウザで開く（マウスのとき。トラックパッドは ⌃クリック） |
| ⌘B | サイドバーを開け閉めする |
| ⌘U | Claude の利用上限を見る |
| ⌘I | 背景の絵を替える |
| ⌘G | いまのプロジェクトで最後に更新された Markdown を Neovim で開く |
| ⌘⇧M | エージェントの効果音を消す・戻す |
| Ctrl+Q | herdr のプレフィックス |

## 背景の絵

人物が持っている半紙の絵は、ターミナルを開いたときと、毎時 00 分・30 分に替わる。絵は著作権の切れた名画 650 点で、[term-art](https://github.com/TEIKOTA/term-art) から数枚ずつ取ってくる。題名と作者は `term-bg` で見られる。

```sh
term-bg              # 今の絵の題名・作者・流派
term-bg open         # 元の絵をブラウザで開く
term-bg add 絵.jpg    # 自分の画像を足す
```

## 新しい Mac に入れる

自分用の手順です。アプリをまとめて入れ、設定も変えるので、使う場合は必要な部分だけ持っていってください。

```sh
xcode-select --install          # 先に Command Line Tools（git が使えるようになる）
git clone https://github.com/TEIKOTA/dotfiles.git ~/dotfiles
~/dotfiles/setup.sh
```

`setup.sh` は何度流してもよく、次のことをします。

1. Homebrew と `Brewfile` のもの、フォントを入れる
2. pre-commit フック（gitleaks）を有効にする
3. 設定ファイルをリンクする（ぶつかるファイルは `~/.dotfiles-backup/<日時>/` へ移す）
4. GitHub CLI にログインする
5. Claude Code と Codex を入れ、Claude Code の設定を書き足す
6. AltTab・Rectangle・macOS の設定を入れる
7. `scripts/doctor.sh` で点検する

### 手作業で行うこと

| 何を | どうする |
|---|---|
| App Store のアプリ | 最初に入れる: PowerPoint。以前入れていたもの（必要なら）: Word, Excel, LINE, Goodnotes, Kindle, Prime Video, Windows App, Developer |
| Xcode | App Store から（iOS 開発をする Mac だけ） |
| SSH | 鍵を作る（または安全な経路で移す）。ホストの設定は `~/.ssh/config.local` に書く（[例](examples/ssh-config.local.example)、権限は 600） |
| 認証情報 | rclone（`rclone config`）、Supabase、Cloudflare（`cloudflared login`）、Kaggle、各アプリへのログイン |
| Brave | Brave Sync を有効にする。同期されなかったら確かめる設定: 縦タブ、Ctrl+Tab を最近使った順で切り替える、検索エンジン |
| Raycast | 古い Mac の Raycast で設定を書き出し（Export）、新しい Mac で取り込む（Import） |
| conda（研究用） | 必要な Mac だけ miniconda を `~/miniconda3` に入れる。zsh は `~/miniconda3` があるときだけ conda を読み込む |
| Hugging Face CLI | 使うときに `uv tool install huggingface_hub` |
| brave-tab-switcher | 自作の Brave 拡張（プレビュー付きタブ切り替え）。`setup.sh` が `~/src/brave-tab-switcher` に取ってくる。`brave://extensions` で「デベロッパーモード」→「パッケージ化されていない拡張機能を読み込む」で `extension/` を選び、`brave://extensions/shortcuts` で「［Karabiner 用］…次のタブへ」に `⌃Q`、「…前のタブへ」に `⌃⇧Q`、「Ctrl 押下の通知」に `⌘⇧8`、「Ctrl 解放の通知」に `⌘⇧9` を割り当てる（Karabiner が Brave の中だけ `Ctrl+Tab` → `⌃Q` に付け替え、左 Ctrl の押下・解放を `⌘⇧8` / `⌘⇧9` で知らせる） |
| mdview.nvim | 開発するなら `gh repo clone TEIKOTA/mdview.nvim ~/src/mdview.nvim`（無くても nvim は GitHub から取ってくる） |

## 構成

```
dotfiles
├── setup.sh           # 新しい Mac を組み立てる入口
├── Brewfile           # アプリと CLI
│
│   # ホームへリンクするもの（中身はホームからの相対パス。1 フォルダが stow の 1 パッケージ）
├── zsh/               # .zshenv, .zprofile, .zshrc, 用途ごとの設定
├── ghostty/           # ターミナルの設定と配色
├── term-bg/           # 背景の人物と、その絵を替えるコマンド
├── herdr/             # タブと分割の設定。plugins/ に自作の 2 つ
│                      #   tab-numbers: タブの番号 / usage: Claude の利用上限
├── nvim/              # init.lua, lua/config/（基本）, lua/plugins/（プラグインごと）
├── claude/            # Claude Code の CLAUDE.md, ステータスライン, フック, スキル
├── karabiner/         # キーとマウスのボタンの割り当て
├── git/  lazygit/     # .gitconfig の共通部分, 共通の gitignore, lazygit の配色
├── ssh/               # 共通の設定だけ（ホストは ~/.ssh/config.local に書く）
├── lopen/             # ssh 先で打った open・pbcopy を手元の Mac で動かす
├── lopen-receiver/    #   その受け取り側（手元の Mac だけに入れる）
├── latex/  conda/     # .latexmkrc, .condarc
│
│   # リンクしないもの
├── scripts/           # link.sh（リンク）, doctor.sh（点検）, フォント, macOS とアプリの設定
├── macos/defaults/    # AltTab と Rectangle の設定
├── examples/          # マシンごとの設定（*.local）の例
├── docs/DESIGN.md     # 決めたことと、その理由
├── .githooks/         # コミット前に秘密情報を検査する
└── .github/           # push のたびに、まっさらな macOS でリンクとフックを確かめる
```

## 共通設定と端末ごとの設定

共通のファイルは、最後に端末ごとのファイルがあれば読み込む。端末ごとのファイルは `*.local` で、すべて gitignore 済み。

| 共通 | 端末ごと |
|---|---|
| `~/.zprofile` / `~/.zshrc` | `~/.zprofile.local` / `~/.zshrc.local`（[例](examples/zshrc.local.example)） |
| `~/.config/git/config` | `~/.gitconfig`（git が自動で読み、こちらが優先。`git config --global` もここに書く） |
| `~/.ssh/config` | `~/.ssh/config.local` |
| `~/.config/ghostty/config` | `~/.config/ghostty/config.local`（[例](examples/ghostty-config.local.example)） |
| `Brewfile` | `Brewfile.local` |
| `scripts/packages.sh`（入れるパッケージ） | `packages.local`（[例](examples/packages.local.example)） |

## 日々の使い方（同期）

設定はリンクなので、ふだん通り編集すれば dotfiles の中のファイルが変わる。

```sh
cd ~/dotfiles
git status && git diff        # 何が変わったか確かめる（公開リポジトリなので必ず見る）
git commit -am "…"            # pre-commit で gitleaks が秘密情報を検査する
git push
```

別の Mac では `git pull` するだけで反映される（新しいパッケージを足したときは `scripts/link.sh <パッケージ>`）。

- **アプリや CLI を足したとき**: 共通なら `Brewfile`、その Mac だけなら `Brewfile.local` に書く。入っているのに Brewfile に無いものは `brew bundle cleanup --file Brewfile` で一覧できる（`--force` を付けると消すので注意）
- **新しい設定ファイルを管理したいとき**: パッケージのディレクトリにホームからの相対パスで置き、`scripts/packages.sh` に足して `scripts/link.sh <パッケージ>`
- **AltTab・Rectangle の設定を変えたとき**: `python3 -I scripts/macos-prefs.py export`
- **macOS の設定を変えたとき**: `scripts/macos-defaults.sh` に書き足す
- **テキストやコードをダブルクリックで nvim に開く**: `scripts/nvim-app.sh` を 1 回実行する。対象の拡張子はその中の `EXTS`
- **点検**: `scripts/doctor.sh`

## 戻す

```sh
scripts/link.sh --unlink <パッケージ>     # リンクを外す
cp -Rp ~/.dotfiles-backup/<日時>/<パス> ~/<パス>   # 退避した元のファイルを戻す
```

## 管理しないもの

- 秘密情報: ssh の秘密鍵、各種トークン、`gh` や `rclone` の認証
- ホスト名やユーザー名（`*.local` に書く）
- Codex の設定（まだ入れていない）
- ブラウザのプロフィールなど、アプリが書き換え続けるファイル

## ライセンス

[MIT](LICENSE)

herdr の効果音（`herdr/.config/herdr/sounds/`）は、[Salamander Grand Piano](https://github.com/sfzinstruments/SalamanderGrandPiano)（Alexander Holm、[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)）の録音を加工したもの。
