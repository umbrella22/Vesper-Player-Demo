#!/usr/bin/env bash
set -euo pipefail
version=${1:?version}; out=${2:?output dir}; mkdir -p "$out"; out=$(cd "$out" && pwd)
[[ "$(uname -m)" == arm64 && "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
mkdir "$w/dmg"
app="$w/dmg/Vesper.app"; ditto build/macos/Build/Products/Release/vesper_media.app "$app"
test "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")" = "$version"
test "$(lipo -archs "$app/Contents/MacOS/vesper_media")" = arm64
fw="$app/Contents/Frameworks"
test -e "$fw/libmpv.2.dylib"; test -e "$fw/VesperDesktop.framework/VesperDesktop"
python3 scripts/desktop/notices.py "$app/Contents/Resources/licenses"
python3 scripts/desktop/macos-notices.py "$app"
# Install-time identity is intentionally ad hoc until a Developer ID is provided.
codesign --force --sign - --entitlements macos/Runner/Release.entitlements "$app"
codesign --verify --deep --strict "$app"
ln -s /Applications "$w/dmg/Applications"
name="vesper-v$version-macos-arm64.dmg"
hdiutil create -quiet -format UDZO -fs HFS+ -volname Vesper -srcfolder "$w/dmg" "$out/$name"
hdiutil verify "$out/$name" >/dev/null
mkdir "$w/mount"
hdiutil attach -readonly -nobrowse -mountpoint "$w/mount" "$out/$name" >/dev/null
rc=0; codesign --verify --deep --strict "$w/mount/Vesper.app" || rc=$?
hdiutil detach "$w/mount" >/dev/null; test "$rc" = 0
(cd "$out"; shasum -a 256 "$name" >"$name.sha256")
