#!/bin/bash
# できた分類フォルダが、Finder と Dock でどう見えるかを撮る（GitHub Actions の Mac ランナー用）。
# 見本を撮るだけで、合否の確認ではない。撮れなかった物は警告を出して先へ進む。
# Dock へは、この見本のためにランナーの設定を直接書き換えて置く（アプリ本体はこういうことをしない）。
set -uo pipefail
cd "$(dirname "$0")/.."

APP="$PWD/dist/RE-launchpad.app"
PADTOOL="$(swift build --product padtool --show-bin-path)/padtool"
WORK="${RUNNER_TEMP:-/tmp}/padpreview"
OUT="$PWD/dist/preview"
ROOT="$HOME/アプリの分類"
rm -rf "$WORK" "$OUT" "$ROOT"
mkdir -p "$WORK" "$OUT"

python3 scripts/make_fixture.py record normal "$WORK/record" >/dev/null
python3 scripts/make_fixture.py apps "$WORK/Apps" --icons >/dev/null

open -n "$APP" --args -AppleLanguages "(ja)" -ApplePersistenceIgnoreState YES -skipUpdateCheck YES \
  -recordPath "$WORK/record/db" -rootPath "$ROOT" -appDirs "$WORK/Apps" -auto YES
for n in $(seq 1 60); do [ -f "$ROOT/.re-launchpad.json" ] && break; sleep 0.5; done
pkill -x RELaunchpad
[ -f "$ROOT/.re-launchpad.json" ] || { echo "::warning::フォルダができなかったので、見本は撮れない"; exit 0; }

finder_shot() { # finder_shot <フォルダ> <名前>
  osascript -e 'tell application "Finder" to close every window' >/dev/null 2>&1 || echo "::warning::Finder の窓を閉じられなかった"
  open "$1"
  sleep 3
  osascript >/dev/null 2>&1 <<OSA || echo "::warning::Finder の表示を整えられなかった（$2）"
tell application "Finder"
  set w to front Finder window
  set current view of w to icon view
  set toolbar visible of w to true
  set bounds of w to {120, 120, 1020, 640}
  set icon size of icon view options of w to 80
  set arrangement of icon view options of w to arranged by name
end tell
OSA
  sleep 2
  local pid window
  pid="$(pgrep -x Finder | head -1)"
  if window="$("$PADTOOL" window "$pid")"; then
    screencapture -x -o -l "$window" "$OUT/$2.png"
  else
    echo "::warning::Finder の窓の番号が取れなかったので、画面全体を撮る（$2）"
    screencapture -x "$OUT/$2.png"
  fi
}

finder_shot "$ROOT" 01-finder-root
finder_shot "$ROOT/しごと道具" 02-finder-folder
finder_shot "$ROOT/未分類" 03-finder-unsorted
osascript -e 'tell application "Finder" to close every window' >/dev/null 2>&1

# Dock に置いた様子
URL="$(python3 -c 'import sys, urllib.parse; print("file://" + urllib.parse.quote(sys.argv[1]) + "/")' "$ROOT")"
defaults write com.apple.dock persistent-others -array-add "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>$URL</string><key>_CFURLStringType</key><integer>15</integer></dict><key>arrangement</key><integer>1</integer><key>displayas</key><integer>1</integer><key>showas</key><integer>2</integer></dict><key>tile-type</key><string>directory-tile</string></dict>"
killall Dock
sleep 8
screencapture -x "$OUT/04-dock.png"
osascript >/dev/null 2>"$WORK/click.err" <<OSA || { echo "::warning::Dock のフォルダを押せなかった: $(cat "$WORK/click.err")"; }
tell application "System Events" to tell process "Dock"
  click UI element "アプリの分類" of list 1
end tell
OSA
sleep 3
screencapture -x "$OUT/05-dock-open.png"

ls -la "$OUT"
rm -rf "$ROOT"
exit 0
