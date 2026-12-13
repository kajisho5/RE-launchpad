#!/bin/bash
# 自動アップデートを通しで確かめる（GitHub Actions の Mac ランナー用）。
#   1. 使い捨ての署名鍵を作る（本物の鍵は使わない）
#   2. 新しいバージョン（9.9.9）を作り、Sparkle の道具で署名して、このランナーの中に仮の配布元を立てる
#   3. 古いバージョン（1.0.0）を入れて起動し、9.9.9 に入れ替わるのを待つ
#   4. 別の鍵で署名した更新（にせもの）を置いたときは、入れ替わらないことを確かめる
set -euo pipefail
cd "$(dirname "$0")/.."

swift build --product padtool
PADTOOL="$(swift build --product padtool --show-bin-path)/padtool"
TOOLS="$(find .build/artifacts -type d -path '*Sparkle/bin' | head -1)"
[ -x "$TOOLS/generate_appcast" ] || { echo "::error::Sparkle の道具が見つからない"; exit 1; }

WORK="${RUNNER_TEMP:-/tmp}/padupdate"
PORT=8765
FEED="http://127.0.0.1:$PORT/appcast.xml"
INSTALLED="$WORK/install/RE-launchpad.app"
rm -rf "${WORK:?}"
mkdir -p "$WORK/site" "$WORK/install" "$WORK/keep"

keys() { # keys <名前>  →  $WORK/<名前>.key と $WORK/<名前>.pub
  local name="$1" both
  both="$("$PADTOOL" keygen)"
  printf '%s' "$both" | sed -n 1p | tr -d '\n' > "$WORK/$name.key"
  printf '%s' "$both" | sed -n 2p | tr -d '\n' > "$WORK/$name.pub"
  [ -s "$WORK/$name.key" ] && [ -s "$WORK/$name.pub" ] || { echo "::error::使い捨ての鍵を作れなかった"; exit 1; }
}
keys real
keys other

build() { # build <バージョン> <通し番号>
  PAD_VERSION="$1" PAD_BUILD="$2" PAD_PUBLIC_KEY="$(cat "$WORK/real.pub")" PAD_FEED_URL="$FEED" PAD_ALLOW_LOCAL_FEED=1 \
    scripts/build_app.sh --native >/dev/null
}

version_of() { /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$1/Contents/Info.plist"; }

publish() { # 新しいバージョンの zip を、本物の鍵で署名して配布元に置く
  find "$WORK/site" -mindepth 1 -delete
  cp "$WORK/keep/RE-launchpad-9.9.9.zip" "$WORK/site/"
  "$TOOLS/generate_appcast" --ed-key-file "$WORK/real.key" --download-url-prefix "http://127.0.0.1:$PORT/" \
    -o "$WORK/site/appcast.xml" "$WORK/site"
  grep -q 'sparkle:edSignature=' "$WORK/site/appcast.xml" || { echo "::error::appcast に署名が入っていない"; cat "$WORK/site/appcast.xml"; exit 1; }
}

forge() { # 配布元の更新情報の署名を、別の鍵で作った署名に差し替える（にせものの更新）
  local good bad
  good="$(sed -n 's/.*sparkle:edSignature="\([^"]*\)".*/\1/p' "$WORK/site/appcast.xml")"
  bad="$("$TOOLS/sign_update" --ed-key-file "$WORK/other.key" -p "$WORK/site/RE-launchpad-9.9.9.zip")"
  [ -n "$good" ] && [ -n "$bad" ] && [ "$good" != "$bad" ] || { echo "::error::にせものの署名を用意できなかった"; exit 1; }
  python3 - "$WORK/site/appcast.xml" "$good" "$bad" <<'PY'
import sys
path, good, bad = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
assert text.count(good) == 1
open(path, "w", encoding="utf-8").write(text.replace(good, bad))
PY
  grep -q "sparkle:edSignature=\"$bad\"" "$WORK/site/appcast.xml" || { echo "::error::署名を差し替えられなかった"; exit 1; }
}

install_old() {
  pkill -x RELaunchpad 2>/dev/null || true
  if [ -e "$INSTALLED" ]; then find "$WORK/install" -mindepth 1 -delete; fi
  ditto "$WORK/keep/old.app" "$INSTALLED"
  [ "$(version_of "$INSTALLED")" = "1.0.0" ] || { echo "::error::古いバージョンを入れられなかった"; exit 1; }
}

launch_old() {
  # 同じ Mac で前に調べた記録が残っていると結果が変わるので、毎回まっさらにする
  defaults delete io.github.kajisho5.relaunchpad 2>/dev/null || true
  open -n "$INSTALLED" --args -ApplePersistenceIgnoreState YES -setup YES -installUpdateNow YES \
    -recordPath "$WORK/nowhere/db" -rootPath "$WORK/root"
}

show_logs() {
  echo "--- 配布元への問い合わせ"; cat "$WORK/server.log" || true
  echo "--- アプリと Sparkle の記録"
  log show --last 5m --style compact \
    --predicate 'process == "RELaunchpad" OR process == "Autoupdate" OR process == "Updater"' 2>/dev/null | tail -120 || true
}

echo "== 新しいバージョンと古いバージョンを作る"
build 9.9.9 99999
ditto -c -k --sequesterRsrc --keepParent dist/RE-launchpad.app "$WORK/keep/RE-launchpad-9.9.9.zip"
build 1.0.0 1
ditto dist/RE-launchpad.app "$WORK/keep/old.app"

echo "== 仮の配布元を立てる"
publish
cat "$WORK/site/appcast.xml"
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$WORK/site" >"$WORK/server.log" 2>&1 &
SERVER=$!
trap 'kill "$SERVER" 2>/dev/null || true; pkill -x RELaunchpad 2>/dev/null || true' EXIT
for n in $(seq 1 40); do curl -fsS "$FEED" >/dev/null 2>&1 && break; sleep 0.5; done
curl -fsS "$FEED" >/dev/null || { echo "::error::仮の配布元が立たなかった"; cat "$WORK/server.log"; exit 1; }

echo "== 古いバージョンを起動し、入れ替わるのを待つ"
install_old
launch_old
updated=""
for n in $(seq 1 180); do
  if [ -f "$INSTALLED/Contents/Info.plist" ] && [ "$(version_of "$INSTALLED" 2>/dev/null)" = "9.9.9" ]; then updated=yes; break; fi
  sleep 1
done
if [ -z "$updated" ]; then
  echo "::error::待っても新しいバージョンに入れ替わらなかった（今は $(version_of "$INSTALLED" 2>/dev/null || echo 不明)）"
  show_logs
  exit 1
fi
codesign --verify --strict --deep "$INSTALLED"
grep -q 'RE-launchpad-9.9.9.zip' "$WORK/server.log" || { echo "::error::配布元から更新ファイルが取られていない"; cat "$WORK/server.log"; exit 1; }
echo "OK: 1.0.0 が、仮の配布元から 9.9.9 に入れ替わった"
# 入れ替えのあと、新しいバージョンが開き直される
reopened=""
for n in $(seq 1 40); do
  if pgrep -x RELaunchpad >/dev/null; then reopened=yes; break; fi
  sleep 0.5
done
if [ -n "$reopened" ]; then echo "OK: 入れ替えのあと、アプリが開き直された"; else echo "::warning::入れ替えのあと、アプリが開き直されたかは確かめられなかった"; fi

echo "== 別の鍵で署名した更新（にせもの）は入れない"
publish
forge
: > "$WORK/server.log"
install_old
launch_old
for n in $(seq 1 120); do grep -q 'appcast.xml' "$WORK/server.log" && break; sleep 0.5; done
grep -q 'appcast.xml' "$WORK/server.log" || { echo "::error::アプリが配布元に問い合わせていない（確かめになっていない）"; show_logs; exit 1; }
# 問い合わせのあと、入れ替えに十分な時間を待っても、古いままであること
for n in $(seq 1 45); do
  [ "$(version_of "$INSTALLED" 2>/dev/null)" = "1.0.0" ] || { echo "::error::にせものの更新が入ってしまった"; exit 1; }
  sleep 1
done
echo "OK: 別の鍵で署名した更新は入らなかった"
cat "$WORK/server.log"
echo "自動アップデートの通し確認が済んだ"
