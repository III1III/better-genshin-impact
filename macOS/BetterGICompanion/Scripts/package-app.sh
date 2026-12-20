#!/bin/bash
set -euo pipefail

PACKAGE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="${PACKAGE_DIR}/dist/BetterGICompanion.app"
CONTENTS_DIR="${APP_DIR}/Contents"

swift build --package-path "${PACKAGE_DIR}" --configuration release
mkdir -p "${CONTENTS_DIR}/MacOS"
cp "${PACKAGE_DIR}/.build/release/BetterGICompanion" "${CONTENTS_DIR}/MacOS/BetterGICompanion"

cat > "${CONTENTS_DIR}/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>BetterGICompanion</string>
    <key>CFBundleIdentifier</key>
    <string>com.iii1iii.bettergi-companion</string>
    <key>CFBundleName</key>
    <string>BetterGICompanion</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "${APP_DIR}"
printf 'Created %s\n' "${APP_DIR}"
