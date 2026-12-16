#!/bin/zsh
# Builds Zones.app into ./build and (optionally) installs it to /Applications.
set -euo pipefail
cd "$(dirname "$0")"

if [[ ! -f Resources/AppIcon.icns ]]; then
  swift Tools/MakeIcon.swift
  iconutil -c icns Resources/AppIcon.iconset -o Resources/AppIcon.icns
  rm -rf Resources/AppIcon.iconset
fi

swift build -c release 2>&1 | tail -5

APP="build/Zones.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/Zones" "$APP/Contents/MacOS/Zones"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"
cp "Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
echo -n "APPL????" > "$APP/Contents/PkgInfo"
xattr -cr "$APP"
codesign --force --deep --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x Zones 2>/dev/null || true
  sleep 1
  rm -rf "/Applications/Zones.app"
  cp -R "$APP" "/Applications/Zones.app"
  open "/Applications/Zones.app"
  echo "Installed and launched /Applications/Zones.app"
fi
