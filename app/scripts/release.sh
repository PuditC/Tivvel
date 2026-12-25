#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
name=Tivvel
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
build=$(plutil -extract CFBundleVersion raw Resources/Info.plist)
echo "Building $name $version (build $build)"

# A single staging area keeps concurrent runs from mixing an image and its checksum.
mkdir -p dist
work="$PWD/dist/.release-work"
if ! mkdir "$work"; then
    echo "Could not create $work. Check for an active or interrupted release." >&2
    exit 1
fi
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM

scripts/build-executable.sh "$work/arm64" arm64
binary="$work/arm64/$name"
lipo "$binary" -verify_arch arm64
if scripts/build-executable.sh "$work/x86_64" x86_64 && lipo "$work/x86_64/$name" -verify_arch x86_64; then
    lipo -create "$binary" "$work/x86_64/$name" -output "$work/$name"
    binary="$work/$name"
    lipo "$binary" -verify_arch arm64
    lipo "$binary" -verify_arch x86_64
else
    echo "WARNING: x86_64 build unavailable. Releasing arm64 only. See compiler output above." >&2
fi

image="$work/image"
app="$image/$name.app"
TIVVEL_EXECUTABLE="$binary" TIVVEL_BUILD_DIR="$image" scripts/build-app.sh
echo "Bundled architectures: $(lipo -archs "$app/Contents/MacOS/$name")"

# Match valid code-signing identities by certificate class and sign by fingerprint.
identities=$(security find-identity -v -p codesigning)
identity=$(awk '/"Developer ID Application: / && !id {id=$2} END {print id}' <<< "$identities")
sign=(--force --options runtime --entitlements Resources/Tivvel.entitlements)
if [[ -n "$identity" ]]; then
    codesign "${sign[@]}" --sign "$identity" --timestamp "$app"
else
    echo "WARNING: NO DEVELOPER ID APPLICATION IDENTITY. AD-HOC BUILD IS NOT NOTARIZED." >&2
    codesign "${sign[@]}" --sign - --timestamp=none "$app"
fi
codesign --verify --deep --strict --all-architectures "$app"

notarize() {
    local upload=$1 staple_target=$2 receipt="$work/notary.plist"
    echo "Submitting ${upload##*/} for notarization..."
    if ! xcrun notarytool submit "$upload" --keychain-profile notary --wait --output-format plist > "$receipt"; then
        if [[ -s "$receipt" ]]; then cat "$receipt" >&2; fi
        return 1
    fi
    if [[ "$(plutil -extract status raw "$receipt")" != Accepted ]]; then
        plutil -p "$receipt" >&2
        return 1
    fi
    xcrun stapler staple "$staple_target"
    xcrun stapler validate "$staple_target"
}

if [[ -n "$identity" ]]; then
    ditto -c -k --sequesterRsrc --keepParent "$app" "$work/$name.zip"
    notarize "$work/$name.zip" "$app"
fi

ln -s /Applications "$image/Applications"
dmg="$work/$name.dmg"
hdiutil create -fs HFS+ -format UDZO -volname "$name" -srcfolder "$image" "$dmg"
if [[ -n "$identity" ]]; then
    codesign --sign "$identity" --timestamp "$dmg"
    codesign --verify --strict "$dmg"
    notarize "$dmg" "$dmg"
fi
hdiutil verify "$dmg"
(
    cd "$work"
    shasum -a 256 "$name.dmg" > "$name.dmg.sha256"
    shasum -a 256 -c "$name.dmg.sha256"
)
# Withdraw any previous checksum before replacing the bytes it described.
rm -f "dist/$name.dmg.sha256"
mv -f "$dmg" "dist/$name.dmg"
mv -f "$work/$name.dmg.sha256" "dist/$name.dmg.sha256"
echo "To publish, run from $PWD:"
printf 'gh release create %q %q %q --title %q --generate-notes --latest\n' \
    "v$version" "dist/$name.dmg" "dist/$name.dmg.sha256" "$name $version"
