#!/bin/bash
set -euo pipefail
app=${1:?Pass the path to StageWidth.app}
expected=31745736d4030b9d9e4ba1b3acbcb53214385627cb42c5754b97a85a1f6e06d0
req='identifier "app.stagewidth.StageWidth" and certificate leaf = H"2258212aad8c077c9cbd983ede3b483fb41a947e"'
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
[[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == app.stagewidth.StageWidth ]]
codesign --verify --strict --all-architectures --verbose=2 -R "=$req" "$app"
for arch in arm64 x86_64; do
    codesign -d --arch "$arch" --extract-certificates="$tmp/$arch-" "$app"
    actual=$(shasum -a 256 "$tmp/$arch-0" | cut -d' ' -f1)
    [[ $actual == "$expected" ]] || { echo "Unexpected signer for $arch" >&2; exit 1; }
done
echo 'Both architectures match the StageWidth release certificate.'
