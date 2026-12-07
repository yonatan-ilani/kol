#!/bin/sh
set -e
cd "$(dirname "$0")"
APP=build/Kol.app
BIN="$APP/Contents/MacOS/Kol"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/AppIcon.iconset
swiftc -O -swift-version 5 main.swift -o "$BIN"

# icon.png is rendered from icon.svg: uv run --with resvg-py python -c "import resvg_py; open('icon.png','wb').write(bytes(resvg_py.svg_to_bytes(svg_path='icon.svg', width=1024, height=1024)))"
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out build/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s * 2)) $((s * 2)) icon.png --out build/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
cp embed.py "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>dev.local.murmur</string>
  <key>CFBundleName</key><string>Kol</string>
  <key>CFBundleExecutable</key><string>Kol</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>NSMicrophoneUsageDescription</key><string>Kol transcribes what you say.</string>
</dict></plist>
EOF
# macOS ties granted permissions to the signature. An ad-hoc signature changes on every build and loses them;
# a self-signed certificate named "Murmur Dev" in the login keychain keeps them (see README).
if security find-identity -p codesigning | grep -q '"Murmur Dev"'; then SIGN="Murmur Dev"; else SIGN=-; fi
codesign --force --sign "$SIGN" --identifier dev.local.murmur "$APP"
echo "built $APP"
