# RE-launchpad 詳細設計書

作成日：2026-12-13　状態：**承認済み（2026-12-13）。採用したデザインは2回目の案1（Liquid Glass・一枚）、明るい画面・暗い画面の両対応。配り方は公証つき直接配布、言葉は日本語＋英語、ライセンスは MIT。**

## 0. ひとことで

macOS 26 で消えた Launchpad のフォルダ分けを、Mac に残っている昔の記録から読み取り、Finder のフォルダ＋エイリアスとして作り直す Mac アプリ。常駐はしないが、開き直すたびに更新できる。ランチャー画面も編集画面も作らない。

別リポにする理由：Mac 専用の配布物（署名・公証つき）で、既存の Web ツール群には載せられないため。

## 1. 着手前の調査結果

### 確認できたこと

| 項目 | 結果 | 根拠 |
|---|---|---|
| 同じことをする既存品 | **見つからなかった。** 記録を読む既存品（LaunchNext、AppGrid、LaunchOS、Launchie）はどれも自前のランチャー画面に取り込む方式。LaunchOS の記事は「Finder のフォルダを Dock に置く」方法を手作業として紹介しているだけ | [LaunchNext](https://github.com/RoversX/LaunchNext)、[LaunchOS の記事](https://launchosapp.com/blog/en/use-folders-after-launchpad-removed/)、[AppGrid](https://appgridmac.com/launchpad-removed-macos-tahoe/) |
| エイリアスの作り方 | Apple 公式の方法がある。`bookmarkData(options: .suitableForBookmarkFile)` で作ったデータを `URL.writeBookmarkData(_:to:)` で書くと、Finder のエイリアスファイルになる | [writeBookmarkData](https://developer.apple.com/documentation/foundation/nsurl/writebookmarkdata(_:to:options:))、[suitableForBookmarkFile](https://developer.apple.com/documentation/foundation/nsurl/bookmarkcreationoptions/suitableforbookmarkfile) |
| Xcode の最新安定バージョン | 27.2（2026-10-29 公開、Swift 6.4.2）。27.3 はまだ RC なので使わない | [xcodereleases.com](https://xcodereleases.com/) |
| GitHub Actions の Mac ランナー | `macos-26`（macOS 26.7.2、既定 Xcode 26.6＝Swift 6.3.3）と `xcode-27`（macOS 27.0.1、Xcode 27.0／27.1（既定）／27.2） | [macos-26 の一覧](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md)、[xcode-27 の一覧](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) |
| 署名・公証 | runway の `mac-notarize.yml` がそのまま使える（ビルド → Developer ID 署名 → 公証 → dmg）。ランナーと Xcode は引数で指定できる | `kajisho5/runway` の `.github/workflows/mac-notarize.yml` |
| リポの状態 | `kajisho5/RE-launchpad` は公開済み。中身は README の1行だけ | GitHub API で確認 |

### 確認できなかったこと・推測

| 項目 | 状態 | 対処 |
|---|---|---|
| Dock にフォルダを足す公式の方法 | 公式 API は見つからなかった。出回っているのは Dock の設定ファイルを直接書き換える非公式の方法だけ（[例](https://github.com/homebysix/docklib)）で、OS の更新で壊れた報告もある | **使わない。** 「できたフォルダを Dock にドラッグ」の案内画面にする |
| macOS 27 に上げたあと記録が残るか | 自分では確かめられない。Launchie の記事（2026-10-01）に「たいてい残る、macOS 27 でも」とあるが、販売元の説明であり一次情報ではない（[記事](https://www.launchie.app/blog/import-launchpad-layout-mac)） | 自動で見つからないときは、ファイルを選んでもらう画面に進む |
| 記録を読むのに必要な権限 | 未確認。記録の場所は利用者ごとの一時フォルダの下で、サンドボックスなしなら追加の許可なしで読める見込み（推測） | 読めなかったときは理由を表示し、ファイルを選ぶ画面へ。実機の代わりにランナーで確かめる（下の 8） |
| `items.type` の数字の意味 | 未確認（どの数字がページ・フォルダ・アプリか） | 数字に頼らない。`apps` 表にあればアプリ、`groups` 表にあって名前があればフォルダ、と表のつながりで判定する。`macos-15` ランナーには本物の Launchpad があるので、実物の記録で確かめる |
| MacRumors の掲示板にある手作りスクリプト | ページが開けず（403）中身を読めていない。検索結果の要約では「一覧からエイリアスを作り直す」もので、昔の記録は読まない | 影響なしと判断（推測） |
| `xcode-27` ランナーが正式提供か | 一覧の告知に「Xcode 27 is now generally available」とあるが、告知の本文は読めていない | 動かなければ `macos-26`＋Xcode 26.6 でビルドする |

## 2. 要件

### やること（最初のバージョン）

1. 昔の記録を自動で探す。無ければ利用者にファイルを選んでもらう（Time Machine から戻したファイルも可）。
2. 読み取った分類を見せる（フォルダ名と中のアプリ。今も入っているか、消えているか）。
3. 書き出し先を選び、分類フォルダとエイリアスを作る。
4. 終わったら Dock への置き方を1画面で案内する。

5. **開き直したら更新する**（2026-12-13 に追加）。新しく入れたアプリを「未分類」フォルダに足し、消えたアプリのエイリアスを片付ける。

### やらないこと

ランチャー画面、常駐、同期、分類の編集画面（移動は Finder でドラッグ）、Finder タグ付け、Dock の自動変更。

### 更新の決まり

- **自分が作ったフォルダの見分け方**：書き出し先に目印のファイル（`.re-launchpad.json`、Finder では見えない）を置く。中身は「これまでに見たアプリの一覧」。場所はアプリの設定にも覚えておき、次に開いたときはまずそこを見る。
- **新しく入れたアプリ**：いま Mac に入っているアプリのうち、目印の一覧に無いもの。これを「未分類」に足し、一覧に加える。利用者が自分で消したエイリアスは一覧に残っているので、勝手に戻らない。
- **消えたアプリ**：書き出し先の中（Finder で動かした先も含む）のエイリアスのうち、指す先のアプリが無くなったもの。**ゴミ箱に入れる**（完全には消さない）。エイリアス以外のファイルには触らない。
- **実行前に必ず一覧を見せる**：「足すもの」「片付けるもの」を見せ、ボタンを押してから行う。変わりが無ければ「変わりはありません」とだけ出す。
- **外付けディスクのアプリ**：ディスクをつないでいないだけのものは、消えたとみなさない（見分けられないときは片付けない側に倒す）。
- 目印の無い同名フォルダは、これまでどおり上書きせず止める。
- アプリを探す場所：`/Applications`、`/System/Applications`、`~/Applications` とその中のフォルダ。

### 守ること

- 元の記録とアプリ本体は書き換えない。記録は一時フォルダに写しを取り、写しを読み取り専用で開く（`db-wal`・`db-shm` があれば一緒に写す）。
- 書き出し先に同じ名前のフォルダがあれば、何も作らずに止めて知らせる。
- フォルダに入れていなかったアプリ（Launchpad の一番上の階層に並んでいたもの）は、最初から「未分類」に入れる（おすすめ。要決定）。こうすると分類フォルダに全部のアプリがそろい、あとの更新と同じ決まりで扱える。
- フォルダの中のページ分けは無くし、1つのフォルダにまとめる（Finder のフォルダにページは無いため）。

### 失敗時の表示

| 起きたこと | 画面に出す言葉（案） | 次にできること |
|---|---|---|
| 記録が無い | 昔の Launchpad の記録が、この Mac に見つかりませんでした | 「ファイルを選ぶ」 |
| 記録が読めない | 記録を開けませんでした（理由を1行で） | 「別のファイルを選ぶ」 |
| 中身が空 | 記録はありましたが、フォルダが1つもありませんでした | 「別のファイルを選ぶ」 |
| アプリが見つからない | この Mac に見つかりません。エイリアスは作りません | そのまま進める（ほかは作る） |
| 同じ名前のフォルダがある | 書き出し先に、もう「◯◯」というフォルダがあります。上書きはしません | 「書き出し先を変える」 |
| 書き込めない | 書き出し先に書き込めませんでした（理由を1行で） | 「書き出し先を変える」 |
| 途中で失敗 | ◯個作ったところで止まりました。作った分は残っています | 「Finder で開く」 |

## 3. 技術選定

| 候補 | 軽さ | 配布サイズ | 作りやすさ | 対応 OS | 将来性 | AI での書きやすさ |
|---|---|---|---|---|---|---|
| **Swift＋SwiftUI（おすすめ）** | ◎ | ◎ 数MB | ◎ エイリアス・アイコン取得が OS の機能そのまま | Mac のみ（今回はそれで足りる） | ◎ | ◎ |
| Tauri（Rust）＋Web 画面 | ○ | ○ 10MB 前後 | △ エイリアス作成は結局 Swift/ObjC を呼ぶ | Win も可（今回は不要） | ○ | ○ |
| コマンドだけ（Swift の CLI） | ◎ | ◎ | ◎ | Mac のみ | ○ | ◎ |

**おすすめ：Swift＋SwiftUI。** 必要な機能（エイリアス、アプリの場所とアイコン）がすべて Apple の機能で、ほかの方式は遠回りになる。CLI だけだと「ターミナルを開く」手順が要り、対象の利用者に合わない。

### 使うものとバージョン

| もの | バージョン | 根拠 |
|---|---|---|
| Xcode | 27.2（リリース用ビルド） | 上の表 |
| Swift | 6.4.2（Xcode 27.2 付属）。パッケージの指定は 6.2 にして Xcode 26.6（Swift 6.3.3）でもテストを通す | 上の表 |
| 動作対象 | macOS 26.0 以降（Launchpad が消えたのが 26 から） | — |
| SQLite | OS 付属（`import SQLite3`） | — |
| 外部ライブラリ | **なし** | — |
| プロジェクトの形 | Swift パッケージだけ（Xcode のプロジェクトファイルは作らない）。`.app` はスクリプトで組み立てる | runway の `tools/untint/build.sh` と同じやり方 |

### 配り方

**公証つきの直接配布（GitHub のリリースに dmg）をおすすめ。** App Store はサンドボックスが必須で、記録の自動検出ができず、毎回ファイルを選んでもらう形になる。直接配布なら自動検出でき、runway の仕組みがそのまま使える。無料で配る。

## 4. 画面構成

窓は1つ。3つの場面を順に切り替える。

1. **探す**：起動直後に記録を探す。見つかれば 2 へ。無ければ「ファイルを選ぶ」。
2. **確かめる**：分類の一覧、書き出し先、「フォルダを作る」。（デザイン3案はこの場面）
3. **できた**：作った数、「Finder で開く」、Dock への置き方の図解。
4. **更新する**（2回目以降はここから始まる）：足すもの・片付けるものの一覧、「更新する」。並べ方は 2 と同じ。

デザイン案は `design/out/a.png`・`b.png`・`c.png`。

| 案 | 図 | 主役 | 異常のとき |
|---|---|---|---|
| A 棚の一覧 | 左にフォルダ、右に中身（Finder と同じ） | 選んだフォルダの中身 | 左の行に色と言葉、右に説明 |
| B 対応の図 | 左が昔、右がこれから。線でつなぐ | つなぐ線 | 線が切れ、切れた先に理由 |
| C 開いたフォルダの一枚 | 全部を開いた形で縦に並べる | アイコンと名前 | その場所のアイコンが点線の空枠に |

### 2回目の案（「もっとプロっぽく、または Liquid Glass で」を受けて）

`design/out/g1.png`・`g2.png`・`g3.png`。1回目の A・B・C は見た目が素朴すぎたので差し替え候補。

| 案 | 形 | 主役 |
|---|---|---|
| 1 Liquid Glass・一枚 | C の並べ方。窓全体が薄いガラス、下の操作はガラスの帯に浮かせる | アイコンと名前 |
| 2 Liquid Glass・サイドバー | A の並べ方。左のガラスの板でフォルダを選び、右に大きなアイコン（macOS 26 の標準の形） | 選んだフォルダの中身 |
| 3 プロ向けの表 | ガラスなし。Finder のリスト表示のように 名前・場所・書き出し結果 を1行ずつ | 1行ごとの結果 |

Liquid Glass は macOS 26 の SwiftUI 標準機能で作る（[glassEffect](https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:))、[GlassButtonStyle](https://developer.apple.com/documentation/swiftui/glassbuttonstyle)、[Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)）。見本はブラウザのぼかしで似せたもので、本物のガラスの屈折や光り方とは細部が違う。本番の見た目はランナーで撮った画像で確かめる。

**採用は案1。** ただし実装では窓の地を半透明にするのをやめ、OS 標準の不透明な地にした（ランナーで撮ると後ろの色を拾って灰色にくすみ、文字が読みにくかったため）。ガラスは下の操作の帯とボタンだけに使う。決まりは `DESIGN.md` に残した。

1回目の中でのおすすめは C。 選ばなくても全部が一目で見え、Launchpad でフォルダを開いたときの見た目に一番近い。A はフォルダが多いときに強いが、1つずつ押さないと中が見えない。B は「何が起きるか」は一番伝わるが、アプリ名が出ない。

色の決まり（3案共通）：正常なときは地と文字の色だけ。消えたアプリは橙＋点線の枠＋言葉、止まる所は赤＋言葉。押せる所は Mac の設定のアクセント色。ダークモードは OS の標準色に従う。

## 5. 部品分割

```
PadCore（画面を持たない。単体テストの対象）
  RecordLocator   記録の場所を求める／あるか調べる
  RecordReader    写しを取り、SQLite を読み取り専用で開いて3つの表を読む
  TreeBuilder     items を parent_id・ordering で並べ、フォルダ→アプリの形に組み立てる
  AppResolver     bundleid から今のアプリの場所を引く（引けなければ「なし」）※差し替え可能
  ExportPlanner   書き出し計画を作る（作るフォルダ、作るエイリアス、飛ばすもの、ぶつかる名前）
  Exporter        計画どおりにフォルダとエイリアスを作る。計画に問題があれば何も作らない
  Manifest        目印のファイルの読み書き（見たアプリの一覧）
  AppScanner      いま入っているアプリを集める ※差し替え可能
  UpdatePlanner   更新計画を作る（未分類に足すもの、ゴミ箱に入れるエイリアス）
  Updater         更新計画どおりに実行する

RELaunchpad（SwiftUI の画面）
  AppModel        場面と状態を1か所で持つ（@Observable）
  FindView / ReviewView / DoneView
```

## 6. データ構造

```swift
struct PadFolder  { let title: String; let apps: [PadApp] }
struct PadApp     { let title: String; let bundleID: String; let location: URL? }  // nil = 見つからない
struct PadLibrary { let folders: [PadFolder]; let looseAppCount: Int }

struct ExportPlan {
    let destination: URL
    let folders: [PlannedFolder]      // 名前、作るエイリアス、飛ばすアプリ
    let conflicts: [String]           // 書き出し先にすでにある名前。空でなければ実行不可
}

enum Stage { case searching, notFound, unreadable(String), empty,
             review(PadLibrary, ExportPlan), exporting, done(ExportResult), failed(ExportFailure) }
```

フォルダ名・ファイル名に使えない文字（`/` と `:`）は `-` に置き換える。同じフォルダ内でアプリ名が重なったら、2つ目以降に「 2」を付ける。

## 7. フォルダ構成

```
Package.swift
Sources/PadCore/…
Sources/RELaunchpad/…          画面、Info.plist、アイコン
Tests/PadCoreTests/…
scripts/make_fixture.py         架空データの記録ファイルを作る（Python 標準ライブラリ）
scripts/build_app.sh            .app を組み立てる
scripts/ci_run_app.sh           ランナーでアプリを動かし、結果を検証して画面を撮る
.github/workflows/test.yml      テスト（macos-26 と xcode-27）
.github/workflows/release.yml   VERSION を変えて main に入ると、署名・公証・リリース
design/  docs/  DESIGN.md  README.md  VERSION  LICENSE
```

## 8. 確かめ方（Mac なしで完結）

1. **単体テスト**：架空データの記録（正常／空／壊れている／WAL つき／消えたアプリ／同じ名前）と、更新の場面（アプリが増えた／消えた／Finder で動かした／自分で消した／目印が壊れた）を `make_fixture.py` で作り、`swift test` を `macos-26` と `xcode-27` で回す。
2. **実物の記録**：`macos-15` ランナー（Launchpad が残っている）で本物の記録を読み、表の構成が想定どおりか確かめる。
3. **アプリを実際に動かす**：ランナーで `.app` を起動し（起動引数で記録と書き出し先を指定）、できたフォルダとエイリアスを別のスクリプトで検証する（エイリアスの指す先が正しいアプリか）。場面ごとの画面を撮って成果物に残す。
4. **配布物**：dmg の署名と公証を `spctl` と `stapler` で確かめる。

## 9. 決めてほしいこと

1. デザインは A・B・C のどれにするか（おすすめ C）。
2. 配り方は「公証つき直接配布・無料」でよいか。
3. 画面の言葉は「日本語＋英語」でよいか（公開リポなので英語も付けるのをおすすめ。Mac の言語設定で切り替わる）。
4. ライセンスは MIT でよいか。
5. フォルダに入れていなかったアプリは、最初から「未分類」に入れてよいか（おすすめ）。Safari など Apple 純正のアプリも「未分類」に入る。

## 10. 実装に入ったらやること（承認後）

- runway の `repos.txt` にこのリポを足し、鍵を配る（runway への書き込み権限をこのセッションに足す必要あり）。
- Bundle ID は `io.github.kajisho5.relaunchpad`。直接配布なので App Store Connect への登録は不要。
- README に「何ができるか／何をしないか／元のファイルに触らないこと」を書く。
- 採用したデザインの決まりを `DESIGN.md` に書く。
