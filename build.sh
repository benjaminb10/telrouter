#!/usr/bin/env bash
set -e

# build.sh - compile and install TelRouter into /Applications.
# Usage: ./build.sh [target]
#   target: whatsapp (default), whatsapp-direct, telegram, signal, custom

# Require the Swift compiler.
if ! command -v swiftc >/dev/null 2>&1; then
    echo "swiftc not found. Install the Xcode Command Line Tools with:"
    echo "    xcode-select --install"
    exit 1
fi

# Pick the URL template from the chosen target.
TARGET="${1:-whatsapp}"
case "$TARGET" in
    whatsapp)        TEMPLATE="https://wa.me/{number}" ;;
    whatsapp-direct) TEMPLATE="whatsapp://send?phone={number}" ;;
    telegram)        TEMPLATE="tg://resolve?phone={number}" ;;
    signal)          TEMPLATE="sgnl://signal.me/#p/+{number}" ;;   # experimental
    custom)
        if [ -z "${URL_TEMPLATE:-}" ]; then
            echo "custom target requires the URL_TEMPLATE env var, for example:"
            echo "    URL_TEMPLATE=\"https://my-dialer.example.com/call?n={number}\" ./build.sh custom"
            exit 1
        fi
        TEMPLATE="$URL_TEMPLATE"
        ;;
    *)
        echo "Unknown target: $TARGET"
        echo "Valid targets: whatsapp, whatsapp-direct, telegram, signal, custom"
        exit 1
        ;;
esac

echo "Building TelRouter for target '$TARGET' with template: $TEMPLATE"

# Lay out the app bundle.
APP="/Applications/TelRouter.app"
MACOS="$APP/Contents/MacOS"
rm -rf "$APP"
mkdir -p "$MACOS"

# Compile the binary.
swiftc -O src/main.swift -o "$MACOS/TelRouter"

# Write the Info.plist by hand so the template and tel scheme are declared.
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>TelRouter</string>
    <key>CFBundleExecutable</key>
    <string>TelRouter</string>
    <key>CFBundleIdentifier</key>
    <string>com.benoudis.telrouter</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>TRURLTemplate</key>
    <string>$TEMPLATE</string>
    <key>CFBundleURLTypes</key>
    <array>
        <dict>
            <key>CFBundleURLName</key>
            <string>Phone Number</string>
            <key>CFBundleURLSchemes</key>
            <array>
                <string>tel</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
PLIST

# Ad-hoc code signature (ignore failure on systems that disallow it).
codesign --force --deep --sign - "$APP" || true

# Register the bundle with Launch Services so it shows up as a tel handler.
/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister -f "$APP"

# Clear the quarantine flag (ignore failure).
xattr -dr com.apple.quarantine "$APP" || true

echo
echo "Done. TelRouter is installed at $APP"
echo
echo "Next steps:"
echo "  1. Open the FaceTime app"
echo "  2. Menu FaceTime > Settings > General"
echo "  3. In 'Default for calls', select TelRouter"
echo
echo "Then test it with:"
echo "    open \"tel:+14155552671\""
