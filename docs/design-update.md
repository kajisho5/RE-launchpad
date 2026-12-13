# RE-launchpad 設計メモ：自動アップデート（バージョン 1.2.0）

作成日：2026-12-14

## ひとことで

新しいバージョンが出たら知らせ、押すとダウンロードして入れ替える。中身は Sparkle に任せる。

## 技術選定

| 候補 | 安全さ | 作る量 | 見た目 | 判断 |
|---|---|---|---|---|
| Sparkle 2.10.1 | 更新ファイルの署名（ed25519）を確かめてから入れる。長年使われている | 少ない | Mac の定番の更新の窓 | **採用** |
| 自作（GitHub のリリースを見て dmg を入れ替える） | 署名の確かめや入れ替えを自分で書くことになり、穴を作りやすい | 多い | 自由 | 不採用 |
| 知らせるだけ（リリースのページを開く） | 入れ替えは人の手 | 最少 | 自由 | 「自動」ではないので不採用 |

- Sparkle のバージョン：2.10.1（[公式のリリース](https://github.com/sparkle-project/Sparkle/releases)、[説明](https://sparkle-project.org/documentation/)）。外部ライブラリはこれ1つ。
- サンドボックスを使わないので、Sparkle の XPC の部品は同梱しない（Sparkle の説明どおり）。

## 動き

| 場面 | 動き |
|---|---|
| ふつうの窓（記録を読む・更新する） | Sparkle がときどき調べ、見つけたら定番の窓を出す。メニューの「アップデートを確認…」でも調べられる |
| ひらく画面 | 窓は出さない。1日に1回まで裏で調べ、見つけたら左下に小さく知らせる。押すと、ふつうの窓に移って Sparkle の窓を出す |

ひらく画面は数秒で閉じるので、その間にダウンロードまでは終わらない。だから「知らせて、押したら入れ替える」形にした。

## 鍵と更新情報

- 鍵（ed25519）は runway の `sparkle-updater-key` が作る。秘密鍵はこのリポの Secret `SPARKLE_PRIVATE_KEY` にだけあり、人の目に触れない。公開鍵は `App/sparkle-public-key.txt`（アプリの Info.plist の `SUPublicEDKey` に入る）。
- リリースのとき、公証済みの dmg を Sparkle の `generate_appcast` で署名して `appcast.xml` を作り、dmg と一緒にリリースに置く。
- アプリが問い合わせる先は `https://github.com/kajisho5/RE-launchpad/releases/latest/download/appcast.xml`。
- リリースの直前に、アプリに入れてある公開鍵で dmg の署名を確かめる（`scripts/verify_appcast.py`）。合わなければ出さない。

## 確かめ方（Mac なしで完結）

`scripts/ci_update.sh`：GitHub の Mac で、使い捨ての鍵と仮の配布元を使って通しで確かめる。

1. 古いバージョン（1.0.0）を入れて起動 → 新しいバージョン（9.9.9）に入れ替わること
2. 別の鍵で署名した更新は、入らないこと

確認用の起動の指定：`-installUpdateNow YES`（すぐ調べて、人に聞かずに入れ替える）、`-skipUpdateCheck YES`（調べない。画面を撮るとき用）。
