#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
pet="$root/../pet"
cd "$root"
build_dir=${TIVVEL_BUILD_DIR:-"$root/build"}
mkdir -p "$build_dir"
executable=${TIVVEL_EXECUTABLE:-}
if [ -z "$executable" ]; then
  stage=$(mktemp -d "$build_dir/.executable.XXXXXX")
  trap 'rm -rf "$stage"' EXIT
  scripts/build-executable.sh "$stage" host
  executable="$stage/Tivvel"
fi
test -x "$executable"
app="$build_dir/Tivvel.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/pet" "$app/Contents/Resources/scripts"
cp "$executable" "$app/Contents/MacOS/Tivvel"
cp Resources/Info.plist "$app/Contents/Info.plist"
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
else
  plutil -remove CFBundleIconFile "$app/Contents/Info.plist"
fi
rsync -a --exclude '/pet.*.html' --exclude '.claude' --exclude shots --exclude tools \
  --exclude '*.bak*' --exclude '*.v1.*' --exclude '*.v2a.*' --exclude '*.v2b.*' \
  --exclude '*.v3a.*' --exclude '*.txt' --exclude 'sheet3d.*' --exclude 'zoom*.png' \
  --exclude viewer.html --exclude outfits/_test.js --exclude proto-v5 --exclude '*.v4-*' \
  --exclude '*.md' "$pet/" "$app/Contents/Resources/pet/"
cp "$root/../LICENSE" "$app/Contents/Resources/LICENSE"
cp scripts/sleep-helper-install.sh scripts/sleep-watchdog.sh "$app/Contents/Resources/scripts/"
codesign --force --deep -s - "$app"
