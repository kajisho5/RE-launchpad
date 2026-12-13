<p align="center"><img src="design/icon-256.png" width="128" height="128" alt="RE-launchpad のアイコン"></p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="brand/wordmark-white.svg">
    <img src="brand/wordmark-black.svg" height="48" alt="RE-launchpad">
  </picture>
</p>

<p align="center"><b>消えた Launchpad のフォルダ分けを、Finder のフォルダとして取り戻す Mac アプリ</b><br>
macOS 26 以降。昔の記録を読み、同じ分類をフォルダとエイリアスで作り直します。常駐しません。</p>

<p align="center">
  <a href="https://github.com/kajisho5/RE-launchpad/releases/latest"><b>ダウンロード</b></a> ·
  <a href="#使い方">使い方</a> ·
  <a href="#困ったとき">困ったとき</a> ·
  <a href="CHANGELOG.md">変更の記録</a> ·
  <a href="#english">English</a>
</p>

<p align="center">
  <a href="https://github.com/kajisho5/RE-launchpad/releases/latest"><img alt="最新のバージョン" src="https://img.shields.io/github/v/release/kajisho5/RE-launchpad?label=version"></a>
  <a href="https://github.com/kajisho5/RE-launchpad/actions/workflows/test.yml"><img alt="自動テスト" src="https://github.com/kajisho5/RE-launchpad/actions/workflows/test.yml/badge.svg?branch=main"></a>
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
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

## 入れ方

1. [リリースのページ](https://github.com/kajisho5/RE-launchpad/releases/latest) から `.dmg` をダウンロードして開きます。
2. 「RE-launchpad」を「アプリケーション」にドラッグします。

macOS 26 以降で動きます。Apple シリコンと Intel の両方に対応しています。Apple の公証を受けています。
バージョン 1.2.0 からは、新しいバージョンが出るとアプリが知らせ、押すと入れ替わります。

## 使い方

1. **開く。** 昔の記録を自動で探して読み、分類を一覧で見せます。もう入っていないアプリは点線の枠で示します。
2. **確かめて「フォルダを作る」を押す。** 書き出し先（はじめはホームの中）に、分類ごとのフォルダとエイリアスができます。書き出し先は下の帯から変えられます。
3. **できたフォルダを Dock に置く。** 終わりの画面に置き方の図が出ます。Dock の区切り線とゴミ箱の間にドラッグします。
4. **次からは、開くと全画面に分類が並びます**（ひらく画面）。フォルダを押すとその場で開き、アプリを押すと起動して画面は閉じます。
5. **アプリを足したり消したりしたら**、ひらく画面の下に知らせが出ます。「分類を更新」を押すと、新しいアプリを「未分類」に足し、無くなったアプリのエイリアスをゴミ箱に入れます。実行の前に、何を足して何を片付けるかを必ず見せます。

分類を変えたいときは、Finder でエイリアスを別のフォルダへドラッグするだけです。フォルダを足すのも、名前を変えるのも Finder でできます。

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
- **分類フォルダができたあとは、開くと全画面に分類とアプリが並ぶ**（ひらく画面）。フォルダは押すとその場で開き、アプリを押すと起動して画面は閉じます。何もない所を押すか Esc キーで閉じます。矢印キーと Return でも選べます。ほかのアプリに移ったときも閉じます。
- **自動アップデート。** 新しいバージョンが出ると知らせ、押すとダウンロードして入れ替えます（バージョン 1.2.0 から）。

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

## 昔の記録の場所

ふつうは次の場所にあります（利用者ごとに違うフォルダの下です）。

```
/private$(getconf DARWIN_USER_DIR)com.apple.dock.launchpad/db/db
```

macOS を上げたあとも残っていることが多いようですが、無くなっていたという報告もあります。
無い場合は、Time Machine などのバックアップから上のファイルを取り出して、アプリで選んでください。

## 作りと確かめ方

- Swift と SwiftUI。記録の読み取りには OS 付属の SQLite を使います。外部のライブラリは、自動アップデート用の [Sparkle](https://sparkle-project.org/) だけです。
- 中身（記録の読み取り、書き出し計画、エイリアス作成、更新）は `Sources/PadCore` にあり、画面から切り離して自動テストで守っています。
- テスト用の記録は `scripts/make_fixture.py` で作る架空のデータです。
- GitHub Actions の Mac で、自動テストに加えて、できたアプリを実際に動かし、作られたフォルダとエイリアスの指す先を検証しています。
- 自動アップデートも、GitHub Actions の Mac で「古いバージョンが新しいバージョンに入れ替わる」「別の鍵で署名した更新は入らない」を毎回通しで確かめています。
- `VERSION` を書き換えて main に入れると、署名・公証つきの `.dmg` と更新情報が自動でリリースされます。

| 知りたいこと | 読む場所 |
|---|---|
| 最初の設計（記録の読み方、フォルダの作り方、更新） | [docs/design.md](docs/design.md) |
| ひらく画面の設計 | [docs/design-launcher.md](docs/design-launcher.md) |
| 自動アップデートの設計 | [docs/design-update.md](docs/design-update.md) |
| 見た目の決まり | [DESIGN.md](DESIGN.md) |
| バージョンごとの変更 | [CHANGELOG.md](CHANGELOG.md) |

### 自分でビルドする

Xcode 26 以降の入った Mac で、次を実行します。`dist/RE-launchpad.app` ができます。

```
swift test
scripts/build_app.sh --native
```

## 困ったとき

**「昔の Launchpad の記録が、この Mac に見つかりませんでした」と出る。**
macOS を上げたときに記録が消えていることがあります。Time Machine などのバックアップに、上の「昔の記録の場所」のファイルが残っていれば、取り出して「ファイルを選ぶ」から選んでください。バックアップにも無い場合は、分類を戻せません。

**「同じ名前のフォルダがあるので止めています」と出て進めない。**
書き出し先に、同じ名前のフォルダがすでにあります。上書きはしないので、そのフォルダの名前を変えるか、下の帯から別の書き出し先を選んでください。

**アプリが点線の枠になっている。**
記録には載っているけれど、いまの Mac に入っていないアプリです。エイリアスは作りません。あとで入れ直すと、次に更新したとき「未分類」に入ります。

**最初から作り直したい。**
できた分類フォルダの名前を変えるか消してから、もう一度開いてください。

**ひらく画面ではなく、記録を読む窓・更新の窓を出したい。**
ひらく画面の右下の「分類を更新…」を押してください。

**うまく動かない・ほかの不具合。**
[Issues](https://github.com/kajisho5/RE-launchpad/issues) に、macOS のバージョンと、画面に出た文を書いて知らせてください。

## English

RE-launchpad brings back your Launchpad folders on macOS 26 and later. It reads the old Launchpad record that is often still on your Mac and rebuilds the same grouping as ordinary Finder folders filled with aliases, which you can then put in the Dock.

- **Install:** download the `.dmg` from the [latest release](https://github.com/kajisho5/RE-launchpad/releases/latest) and drag the app to Applications. Universal (Apple silicon and Intel), notarized by Apple.
- **First run:** review the folders it found, then create them. If no record is found, you can pick one restored from a backup.
- **After that:** opening the app shows your folders full screen. Click a folder to open it, click an app to launch it. Esc, a click on empty space, or switching to another app closes it.
- **Keeping it current:** newly installed apps are added to “Unsorted” and aliases of removed apps go to the Trash, only after you confirm.
- **Safe by design:** it never modifies the old record or your apps, never overwrites an existing folder, and sends nothing off your Mac. The only network use is checking for and downloading updates, which must be signed with the project’s key ([Sparkle](https://sparkle-project.org/)).
- **Not a Launchpad clone:** no background process, no drag-to-rearrange, no search. The folders in Finder are the source of truth, so you rearrange them in Finder.

The app’s interface is available in Japanese and English.

## ライセンス

MIT License。Launchpad は Apple Inc. の商標です。このアプリは Apple とは関係ありません。
