#!/bin/bash
# dist/RE-launchpad.app を組み立てる（Mac で動かす。GitHub Actions の Mac ランナーを想定）。
#   scripts/build_app.sh            Apple シリコンと Intel の両方で動く形で作る
#   scripts/build_app.sh --native   このランナーの CPU 向けだけ作る（自動テスト用。速い）
set -euo pipefail
cd "$(dirname "$0")/.."

ARCH_FLAGS=(--arch arm64 --arch x86_64)
if [ "${1:-}" = "--native" ]; then ARCH_FLAGS=(); fi

# ふだんは VERSION のファイルと、リリースの通し番号を使う。自動アップデートの通し確認のときだけ、外から差し替える。
VERSION="${PAD_VERSION:-$(tr -d '[:space:]' < VERSION)}"
BUILD="${PAD_BUILD:-${GITHUB_RUN_NUMBER:-1}}"
# 自動アップデートの問い合わせ先と、更新ファイルの署名を確かめる公開鍵（秘密鍵は runway が作り、Secrets にだけある）
FEED_URL="${PAD_FEED_URL:-https://github.com/kajisho5/RE-launchpad/releases/latest/download/appcast.xml}"
PUBLIC_KEY="${PAD_PUBLIC_KEY:-$(tr -d '[:space:]' < App/sparkle-public-key.txt)}"
APP="dist/RE-launchpad.app"

python3 scripts/check_strings.py
swift build -c release --product RELaunchpad ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN="$(swift build -c release --product RELaunchpad ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"} --show-bin-path)/RELaunchpad"
[ -x "$BIN" ] || { echo "実行ファイルが見つからない: $BIN" >&2; exit 1; }

rm -rf dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/RELaunchpad"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" -e "s|__FEED_URL__|$FEED_URL|" -e "s|__PUBLIC_KEY__|$PUBLIC_KEY|" \
  App/Info.plist > "$APP/Contents/Info.plist"
# 通し確認では、このランナーの中に立てた仮の配布元（http）へ問い合わせる。その許可は確認用のビルドにだけ入れる。
if [ "${PAD_ALLOW_LOCAL_FEED:-}" = "1" ]; then
  plutil -insert NSAppTransportSecurity -json '{"NSAllowsLocalNetworking": true}' "$APP/Contents/Info.plist"
fi
plutil -lint "$APP/Contents/Info.plist"

# Sparkle を同梱する。サンドボックスを使わないので、XPC の部品は入れない（Sparkle の説明どおり）
SPARKLE="$(find .build/artifacts -type d -path '*macos-arm64_x86_64/Sparkle.framework' | head -1)"
[ -d "$SPARKLE" ] || { echo "Sparkle.framework が見つからない" >&2; exit 1; }
mkdir -p "$APP/Contents/Frameworks"
ditto "$SPARKLE" "$APP/Contents/Frameworks/Sparkle.framework"
FW="$APP/Contents/Frameworks/Sparkle.framework"
rm -rf "$FW/Versions/B/XPCServices" "$FW/XPCServices"
if ! otool -l "$APP/Contents/MacOS/RELaunchpad" | grep -q '@executable_path/../Frameworks'; then
  install_name_tool -add_rpath '@executable_path/../Frameworks' "$APP/Contents/MacOS/RELaunchpad"
fi

for lang in ja en; do
  mkdir -p "$APP/Contents/Resources/$lang.lproj"
  cp "App/$lang.lproj/Localizable.strings" "$APP/Contents/Resources/$lang.lproj/"
  plutil -lint "$APP/Contents/Resources/$lang.lproj/Localizable.strings"
done

# アイコン（1024px の PNG から、必要な大きさをそろえて .icns にする）
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" App/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" App/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# その場で動かせるよう、仮の署名を付ける（配布用の署名と公証は runway が付け直す）
codesign --force --sign - "$FW/Versions/B/Autoupdate"
codesign --force --sign - "$FW/Versions/B/Updater.app"
codesign --force --sign - "$FW"
codesign --force --sign - "$APP"
codesign --verify --strict --deep "$APP"
ARCHS="$(lipo -archs "$APP/Contents/MacOS/RELaunchpad")"
echo "対応する CPU: $ARCHS"
if [ "${1:-}" != "--native" ]; then
  for arch in arm64 x86_64; do
    case " $ARCHS " in *" $arch "*) ;; *) echo "$arch 向けが入っていない" >&2; exit 1 ;; esac
  done
fi
echo "できた: ${APP}（バージョン ${VERSION}）"
