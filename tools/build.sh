#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-local}
case "$mode" in
    local)   archs=("$(uname -m)"); signer=- ;;
    release) archs=(arm64 x86_64); signer=2258212AAD8C077C9CBD983EDE3B483FB41A947E ;;
    *) exit 2 ;;
esac
mkdir -p build
stage=$(mktemp -d "$PWD/build/pack.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/StageWidth.app"
root="$app/Contents"
mkdir -p "$root/MacOS" "$root/Resources"
cp Info.plist "$root/"
cp Resources/StageWidth.icns "$root/Resources/"
cp -R Resources/{en,ru}.lproj "$root/Resources/"
parts=()
for arch in "${archs[@]}"; do
    swiftc -module-cache-path build/modules -target "$arch-apple-macos15.0" -import-objc-header Sources/WindowIDs.h -O Sources/*.swift -o "$stage/$arch"
    parts+=("$stage/$arch")
done
bin="$root/MacOS/StageWidth"
if [[ $mode == local ]]; then
    plutil -replace CFBundleIdentifier -string app.stagewidth.StageWidth.local "$root/Info.plist"
    cp "${parts[0]}" "$bin"
else
    lipo -create "${parts[@]}" -output "$bin"
    case "$(lipo -archs "$bin")" in
        "arm64 x86_64"|"x86_64 arm64") ;;
        *) echo "Unexpected architecture list" >&2; exit 1 ;;
    esac
fi
chmod 755 "$bin"
codesign --force --sign "$signer" --timestamp=none --options runtime "$app"
codesign --verify --strict --verbose=2 "$app"
if [[ $mode == local ]]; then
    mkdir -p build/local
    ditto "$app" build/local/StageWidth.app
    codesign --verify --strict build/local/StageWidth.app
    echo 'Local build in build/local/StageWidth.app'
    exit
fi
bash tools/verify.sh "$app"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
archive="StageWidth-$version-universal.zip"
mkdir -p dist
ditto -c -k --norsrc --keepParent "$app" "$stage/$archive"
ditto -x -k "$stage/$archive" "$stage/check"
bash tools/verify.sh "$stage/check/StageWidth.app"
mv "$stage/$archive" "dist/$archive"
(cd dist && shasum -a 256 "$archive" > "$archive.sha256" && shasum -a 256 -c "$archive.sha256")
