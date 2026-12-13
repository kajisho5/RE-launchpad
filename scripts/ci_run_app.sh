#!/bin/bash
# GitHub Actions の Mac ランナーで、できたアプリを実際に動かして確かめる。
#   1. 架空の記録と架空のアプリを用意する
#   2. アプリを起動し、場面ごとに画面を撮る（dist/screenshots）
#   3. 「フォルダを作る」まで自動で進め、できたフォルダとエイリアスを検証する
#   4. アプリを足す・消すをしてから開き直し、更新を検証する
set -euo pipefail
cd "$(dirname "$0")/.."

APP="$PWD/dist/RE-launchpad.app"
[ -d "$APP" ] || { echo "先に scripts/build_app.sh を実行する" >&2; exit 1; }
swift build --product padtool
PADTOOL="$(swift build --product padtool --show-bin-path)/padtool"

WORK="${RUNNER_TEMP:-/tmp}/padrun"
SHOTS="$PWD/dist/screenshots"
ROOT="$HOME/アプリの分類"
ROOT_EN="$HOME/App Folders"
rm -rf "$WORK" "$SHOTS" "$ROOT" "$ROOT_EN"
mkdir -p "$WORK" "$SHOTS"

python3 scripts/make_fixture.py record normal "$WORK/record" >/dev/null
python3 scripts/make_fixture.py apps "$WORK/Apps" --icons >/dev/null
RECORD="$WORK/record/db"
RECORD_SUM="$(shasum -a 256 "$RECORD" | cut -d' ' -f1)"

launch() { # launch <言語> <書き出し先> [追加の引数…]
  local lang="$1" root="$2"; shift 2
  open -n "$APP" --args -AppleLanguages "($lang)" -ApplePersistenceIgnoreState YES -skipUpdateCheck YES \
    -recordPath "$RECORD" -rootPath "$root" -appDirs "$WORK/Apps" "$@"
  local n
  for n in $(seq 1 40); do
    pgrep -x RELaunchpad >/dev/null && break
    sleep 0.5
  done
  pgrep -x RELaunchpad >/dev/null || { echo "::error::アプリが起動しなかった"; exit 1; }
}

quit() {
  pkill -x RELaunchpad || true
  local n
  for n in $(seq 1 40); do
    pgrep -x RELaunchpad >/dev/null || return 0
    sleep 0.25
  done
  echo "::error::アプリが終了しなかった"; exit 1
}

shot() { # shot <名前>
  sleep 4
  pgrep -x RELaunchpad >/dev/null || { echo "::error::画面を撮る前にアプリが落ちた（$1）"; exit 1; }
  local pid window
  pid="$(pgrep -x RELaunchpad | head -1)"
  if window="$("$PADTOOL" window "$pid")"; then
    screencapture -x -o -l "$window" "$SHOTS/$1.png"
  else
    echo "::warning::窓の番号が取れなかったので、画面全体を撮る（$1）"
    screencapture -x "$SHOTS/$1.png"
  fi
  [ -s "$SHOTS/$1.png" ] || { echo "::error::画面が撮れなかった（$1）"; exit 1; }
}

wait_for() { # wait_for <説明> <条件のコマンド…>
  local what="$1" n; shift
  for n in $(seq 1 80); do
    "$@" >/dev/null 2>&1 && return 0
    sleep 0.5
  done
  echo "::error::待っても起きなかった: $what"; exit 1
}

echo "== 確かめる場面（日本語・明るい／暗い、英語）"
launch ja "$ROOT" -appearance light; shot 01-review-light; quit
[ ! -e "$ROOT" ] || { echo "::error::確かめる場面を開いただけで、書き出し先に何かできている"; exit 1; }
launch ja "$ROOT" -appearance dark; shot 02-review-dark; quit
launch en "$ROOT_EN" -appearance light; shot 03-review-en; quit
[ ! -e "$ROOT" ] && [ ! -e "$ROOT_EN" ] || { echo "::error::見ただけで書き出し先に何かできている"; exit 1; }

echo "== 同じ名前のフォルダがあるとき"
mkdir -p "$ROOT/音あそび"
launch ja "$ROOT" -appearance light; shot 04-conflict-light; quit
launch ja "$ROOT" -appearance dark -auto YES; shot 05-conflict-dark; quit
[ "$(ls -A "$ROOT")" = "音あそび" ] || { echo "::error::止まるはずなのに何か作った"; ls -la "$ROOT"; exit 1; }
[ -z "$(ls -A "$ROOT/音あそび")" ] || { echo "::error::もとからあるフォルダに何か入れた"; exit 1; }
rm -rf "$ROOT"

echo "== 記録が無いとき"
open -n "$APP" --args -AppleLanguages "(ja)" -ApplePersistenceIgnoreState YES -skipUpdateCheck YES \
  -recordPath "$WORK/nowhere/db" -rootPath "$ROOT" -appDirs "$WORK/Apps" -appearance light
wait_for "アプリの起動" pgrep -x RELaunchpad
shot 06-no-record; quit

echo "== フォルダを作る"
launch ja "$ROOT" -appearance light -auto YES
wait_for "目印のファイルができる" test -f "$ROOT/.re-launchpad.json"
shot 07-done-light; quit
"$PADTOOL" verify "$ROOT" > "$WORK/export.json"
python3 scripts/ci_verify.py export "$WORK/export.json" "$WORK/Apps"

echo "== 変わりが無いときに開き直す"
launch ja "$ROOT" -appearance light -setup YES; shot 08-no-change; quit

echo "== ひらく画面（分類フォルダがあるときに、何も指定せず開く）"
BEFORE_LAUNCHER="$(cd "$ROOT" && find . | LC_ALL=C sort | shasum -a 256 | cut -d' ' -f1)"
STARTED="$(python3 -c 'import time; print(time.time())')"
launch ja "$ROOT"
wait_for "ひらく画面の窓が出る" "$PADTOOL" window "$(pgrep -x RELaunchpad | head -1)"
python3 -c "import sys, time; print('ひらく画面が出るまで: %.1f 秒（0.5 秒きざみの目安）' % (time.time() - float(sys.argv[1])))" "$STARTED"
shot 12-launcher
key() { osascript -e "tell application \"System Events\" to key code $1" >/dev/null 2>"$WORK/key.err" || { echo "::warning::キーを送れなかった: $(cat "$WORK/key.err")"; return 1; }; }
if key 124 && key 36; then shot 13-launcher-folder; else echo "::warning::キーでフォルダを開く場面は撮れなかった"; fi
if key 53 && key 53; then
  wait_for "Esc で、何も開かずに終わる" bash -c '! pgrep -x RELaunchpad'
  echo "OK: Esc でフォルダを閉じ、もう一度の Esc で終わった"
else
  quit
fi
launch en "$ROOT"; shot 14-launcher-en; quit
[ -z "$(find "$WORK/Apps" -name launched)" ] || { echo "::error::見ただけなのに、アプリが開かれている"; find "$WORK/Apps" -name launched; exit 1; }

echo "== ひらく画面からアプリを開く"
launch ja "$ROOT" -launchItem "ソラノート"
wait_for "押したアプリが実際に起動する" test -f "$WORK/Apps/ソラノート.app/Contents/launched"
wait_for "開いたあと、RE-launchpad が終わる" bash -c '! pgrep -x RELaunchpad'
[ "$(find "$WORK/Apps" -name launched | wc -l | tr -d ' ')" = "1" ] || { echo "::error::押していないアプリまで開かれている"; find "$WORK/Apps" -name launched; exit 1; }
rm -f "$WORK/Apps/ソラノート.app/Contents/launched"
[ "$(cd "$ROOT" && find . | LC_ALL=C sort | shasum -a 256 | cut -d' ' -f1)" = "$BEFORE_LAUNCHER" ] || { echo "::error::ひらく画面を使っただけで、分類フォルダの中身が変わっている"; exit 1; }
echo "OK: ひらく画面からアプリが開き、RE-launchpad は終わった。分類フォルダは変わっていない"

echo "== アプリを1つ足し、1つ消してから開き直す"
python3 scripts/ci_verify.py change "$WORK/Apps"
launch ja "$ROOT" -appearance light -setup YES; shot 09-update-light; quit
launch ja "$ROOT" -appearance dark -setup YES; shot 10-update-dark; quit
launch ja "$ROOT"; shot 15-launcher-notice; quit
"$PADTOOL" verify "$ROOT" > "$WORK/before-update.json"
python3 scripts/ci_verify.py export "$WORK/before-update.json" "$WORK/Apps" --after-change
launch ja "$ROOT" -appearance light -auto YES
wait_for "新しいアプリのエイリアスができる" python3 scripts/ci_verify.py has-newcomer "$ROOT"
shot 11-updated; quit
"$PADTOOL" verify "$ROOT" > "$WORK/update.json"
python3 scripts/ci_verify.py update "$WORK/update.json" "$WORK/Apps"

echo "== 記録を自動で見つける（場所を指定せずに起動する）"
# 利用者の Mac と同じ場所に架空の記録を置き、アプリが自分で見つけて読めるかを確かめる
USUAL="/private$(getconf DARWIN_USER_DIR)com.apple.dock.launchpad/db"
ROOT_AUTO="$HOME/アプリの分類 自動"
rm -rf "$ROOT_AUTO"
if [ -e "$USUAL" ]; then mv "$USUAL" "$WORK/usual-backup"; fi
mkdir -p "$USUAL"
cp "$RECORD" "$USUAL/db"
open -n "$APP" --args -AppleLanguages "(ja)" -ApplePersistenceIgnoreState YES -skipUpdateCheck YES \
  -rootPath "$ROOT_AUTO" -appDirs "$WORK/Apps" -appearance light -auto YES
wait_for "自動で見つけた記録から、目印のファイルができる" test -f "$ROOT_AUTO/.re-launchpad.json"
quit
[ -d "$ROOT_AUTO/しごと道具" ] || { echo "::error::自動で見つけた記録からフォルダができていない"; exit 1; }
[ "$(shasum -a 256 "$USUAL/db" | cut -d' ' -f1)" = "$RECORD_SUM" ] || { echo "::error::いつもの場所の記録が書き換わっている"; exit 1; }
[ "$(ls -A "$USUAL")" = "db" ] || { echo "::error::いつもの場所の記録のそばにファイルが増えている"; ls -la "$USUAL"; exit 1; }
rm -rf "$USUAL" "$ROOT_AUTO"
if [ -e "$WORK/usual-backup" ]; then mv "$WORK/usual-backup" "$USUAL"; fi
echo "OK: いつもの場所の記録を自動で見つけて読めた"

echo "== 元の記録が変わっていないこと"
[ "$(shasum -a 256 "$RECORD" | cut -d' ' -f1)" = "$RECORD_SUM" ] || { echo "::error::元の記録が書き換わっている"; exit 1; }
[ "$(ls -A "$WORK/record")" = "db" ] || { echo "::error::元の記録のそばにファイルが増えている"; ls -la "$WORK/record"; exit 1; }

rm -rf "$ROOT" "$ROOT_EN"
ls -la "$SHOTS"
echo "すべて確認できた"
