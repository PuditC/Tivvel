#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
pet="$root/../pet"
cd "$root"
executable=${TIVVEL_EXECUTABLE:-}
if [ -z "$executable" ]; then
  swift build -c release --disable-sandbox
  executable="$root/.build/release/Tivvel"
fi
test -x "$executable"
app="$root/build/Tivvel.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/pet" "$app/Contents/Resources/scripts"
cp "$executable" "$app/Contents/MacOS/Tivvel"
icon=''
if [ -f "$root/Resources/AppIcon.icns" ]; then cp "$root/Resources/AppIcon.icns" "$app/Contents/Resources/AppIcon.icns"; icon='<key>CFBundleIconFile</key><string>AppIcon</string>'; fi
cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.crafnia.tivvel</string>
  <key>CFBundleName</key><string>Tivvel</string>
  <key>CFBundleDisplayName</key><string>Tivvel</string>
  <key>CFBundleExecutable</key><string>Tivvel</string>
  ${icon}
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSAppleEventsUsageDescription</key>
  <string>Tivvel uses Apple Events to bring the Claude question window to front. Tivvel ใช้ Apple Events เพื่อพาไปยังหน้าต่างคำถามของ Claude</string>
</dict></plist>
EOF
rsync -a --exclude '/pet.*.html' --exclude '.claude' --exclude shots --exclude tools \
  --exclude '*.bak*' --exclude '*.v1.*' --exclude '*.v2a.*' --exclude '*.v2b.*' \
  --exclude '*.v3a.*' --exclude '*.txt' --exclude 'sheet3d.*' --exclude 'zoom*.png' \
  --exclude viewer.html --exclude outfits/_test.js --exclude proto-v5 --exclude '*.v4-*' \
  --exclude '*.md' "$pet/" "$app/Contents/Resources/pet/"
cp "$root/../LICENSE" "$app/Contents/Resources/LICENSE"
cp scripts/sleep-helper-install.sh scripts/sleep-watchdog.sh "$app/Contents/Resources/scripts/"
codesign --force --deep -s - "$app"
