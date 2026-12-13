<p align="center">
  <img src="design/icon-256.png" width="128" height="128" alt="">
</p>
<h1 align="center">RE-launchpad</h1>
<p align="center">macOS 26 で消えた Launchpad のフォルダ分けを、Finder のフォルダとして取り戻す Mac アプリ</p>

<p align="center">
  <a href="https://github.com/kajisho5/RE-launchpad/releases/latest">ダウンロード</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/review-dark.png">
    <img src="docs/screenshots/review-light.png" width="720" alt="読み取った分類の一覧。フォルダごとにアプリが並び、もう無いアプリは点線の枠で示される">
  </picture>
</p>

macOS 26（Tahoe）で Launchpad が無くなり、自分で作ったフォルダ分けが使えなくなりました。
でも、昔の Launchpad の記録は Mac の中に残っていることがあります。
RE-launchpad はその記録を読み、同じ分類を **Finder のフォルダとエイリアス** として作り直します。
できたフォルダを Dock に置けば、Apple 純正の仕組みだけで、前と同じ分類からアプリを開けます。

## できあがりの見え方

Finder では、分類ごとのフォルダが並びます。中身はアプリへのエイリアスで、アプリのアイコンのまま表示され、開くとアプリが起動します。

<p>
  <img src="docs/screenshots/finder-root.png" width="420" alt="Finder で開いた分類フォルダ。フォルダが5つ並ぶ">
  <img src="docs/screenshots/finder-folder.png" width="420" alt="フォルダの中身。アプリのアイコンのエイリアスが並ぶ">
</p>

Dock に置くと、押したときに分類が開きます。

<p>
  <img src="docs/screenshots/dock-open.png" width="560" alt="Dock に置いた分類フォルダを押した様子">
</p>

分類フォルダができたあとに RE-launchpad を開くと、全画面に並びます（ひらく画面）。フォルダは押すとその場で開きます。

<p>
  <img src="docs/screenshots/launcher.png" width="420" alt="ひらく画面。分類の札と、未分類のアプリが並ぶ">
  <img src="docs/screenshots/launcher-folder.png" width="420" alt="ひらく画面でフォルダを開いた様子">
</p>

画像は GitHub の Mac で、架空のアプリを使って撮ったものです（後ろが黒いのは、その Mac の壁紙が黒いためです）。

## できること

- 昔の Launchpad の記録を自動で探して読む。見つからなければ、ファイルを選んで読む（Time Machine から戻したファイルも読めます）。
- 読み取った分類を一覧で見せる。アプリが今も入っているか、もう無いかも分かります。
- 選んだ場所に、分類フォルダとエイリアスを作る。フォルダに入れていなかったアプリは「未分類」にまとめます。
- 開き直すたびに更新する。新しく入れたアプリを「未分類」に足し、無くなったアプリのエイリアスをゴミ箱に入れます。実行の前に、何を足して何を片付けるかを必ず見せます。
- Dock への置き方を案内する。
- **分類フォルダができたあとは、開くと全画面に分類とアプリが並ぶ**（ひらく画面）。フォルダは押すとその場で開き、アプリを押すと起動して画面は閉じます。何もない所を押すか Esc キーで閉じます。矢印キーと Return でも選べます。

- **自動アップデート。** 新しいバージョンが出ると知らせ、押すとダウンロードして入れ替えます（バージョン 1.2.0 から）。

最初から作り直したいときは、できた分類フォルダを別の名前に変えるか消してから、もう一度開いてください。

## しないこと

- 昔の Launchpad そのものにはなりません。ひらく画面は Finder のフォルダを見せるだけで、並びは名前順です。画面の上での並べ替え・検索・指でつまむ呼び出しはありません（それが欲しい場合は、ほかのアプリが向いています）。
- 常駐しません。開いている間だけ動きます。ひらく画面は、Dock の RE-launchpad を押して呼び出します。
- 分類を編集する画面はありません。移動は Finder でドラッグしてください。
- Dock を自動で書き換えません。フォルダを Dock に置くのは、ご自身のドラッグです。
- 複数の Mac の同期はしません。

## 元のファイルには触りません

- **昔の記録は書き換えません。** 一時的な写しを取り、写しのほうを読みます。
- **アプリ本体には触りません。** 作るのはエイリアス（近道）だけです。
- **すでにあるフォルダは上書きしません。** 書き出し先に同じ名前のフォルダがあれば、何も作らずに止めて知らせます。
- **片付けは「ゴミ箱に入れる」です。** 完全には消しません。対象は、このアプリが作ったフォルダの中の、アプリが無くなったエイリアスだけです。
- 記録もアプリの一覧も、Mac の外に出ません。通信するのは、新しいバージョンがあるかを GitHub に問い合わせるときと、更新をダウンロードするときだけです。
- 更新ファイルは、このプロジェクトの鍵で署名したものだけを受け取ります（仕組みは [Sparkle](https://sparkle-project.org/)）。

## 入れ方

1. [リリースのページ](https://github.com/kajisho5/RE-launchpad/releases/latest) から `.dmg` をダウンロードして開きます。
2. 「RE-launchpad」を「アプリケーション」にドラッグします。

macOS 26 以降で動きます。Apple の公証を受けています。

## 昔の記録の場所

ふつうは次の場所にあります（利用者ごとに違うフォルダの下です）。

```
/private$(getconf DARWIN_USER_DIR)com.apple.dock.launchpad/db/db
```

macOS を上げたあとも残っていることが多いようですが、無くなっていたという報告もあります。
無い場合は、Time Machine などのバックアップから上のファイルを取り出して、アプリで選んでください。

## 作りと確かめ方

- Swift と SwiftUI。外部のライブラリは使っていません。記録の読み取りには OS 付属の SQLite を使います。
- 中身（記録の読み取り、書き出し計画、エイリアス作成、更新）は `Sources/PadCore` にあり、画面から切り離して自動テストで守っています。
- テスト用の記録は `scripts/make_fixture.py` で作る架空のデータです。
- GitHub Actions の Mac で、自動テストに加えて、できたアプリを実際に動かし、作られたフォルダとエイリアスの指す先を検証しています。
- `VERSION` を書き換えて main に入れると、署名・公証つきの `.dmg` が自動でリリースされます。

設計は [docs/design.md](docs/design.md)、見た目の決まりは [DESIGN.md](DESIGN.md) にあります。

## English

RE-launchpad brings back your Launchpad folders on macOS 26 and later. It reads the old Launchpad record that is often still on your Mac and rebuilds the same grouping as ordinary Finder folders filled with aliases, which you can then put in the Dock. It never modifies the old record or your apps, never overwrites an existing folder, and moves stale aliases to the Trash rather than deleting them. Open it again any time to add newly installed apps to “Unsorted”. Once the folders exist, opening the app shows them full screen: click a folder to open it, click an app to launch it. The folders in Finder stay the source of truth, so you rearrange them in Finder. It does not run in the background.

## ライセンス

MIT License。Launchpad は Apple Inc. の商標です。このアプリは Apple とは関係ありません。
