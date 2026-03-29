#!/bin/zsh
#
# Builds and installs ClaudeWindow.app to /Applications.
#
# Icon is expected at: Claude_dark_bg.png (same directory as this script)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ICON="$SCRIPT_DIR/Claude_dark_bg.png"

if [ ! -f "$ICON" ]; then
    echo "Error: Icon not found: $ICON"
    exit 1
fi

echo "Building ClaudeWindow.app..."

# Compile Swift
echo "  Compiling ClaudeMenu..."
swiftc -o /tmp/ClaudeMenu "$SCRIPT_DIR/ClaudeMenu.swift" -framework Cocoa

# Create app bundle
mkdir -p /Applications/ClaudeWindow.app/Contents/MacOS
mkdir -p /Applications/ClaudeWindow.app/Contents/Resources

cp /tmp/ClaudeMenu /Applications/ClaudeWindow.app/Contents/MacOS/ClaudeMenu
chmod +x /Applications/ClaudeWindow.app/Contents/MacOS/ClaudeMenu

cp "$SCRIPT_DIR/Info.plist" /Applications/ClaudeWindow.app/Contents/Info.plist

# Convert PNG to ICNS
python3 << PYEOF
from PIL import Image
import struct, io

img = Image.open("${ICON}").convert("RGBA")
sizes = [
    (16, 'icp4'), (32, 'icp5'), (64, 'icp6'), (128, 'ic07'),
    (256, 'ic08'), (512, 'ic09'), (1024, 'ic10'),
]
icon_entries = []
for size, code in sizes:
    resized = img.resize((size, size), Image.LANCZOS)
    buf = io.BytesIO()
    resized.save(buf, format='PNG')
    png_data = buf.getvalue()
    entry = code.encode('ascii') + struct.pack('>I', len(png_data) + 8) + png_data
    icon_entries.append(entry)
body = b''.join(icon_entries)
header = b'icns' + struct.pack('>I', len(body) + 8)
with open("/tmp/ClaudeWindow.icns", 'wb') as f:
    f.write(header + body)
PYEOF

# Apply icon
cp /tmp/ClaudeWindow.icns /Applications/ClaudeWindow.app/Contents/Resources/droplet.icns
rm -f /Applications/ClaudeWindow.app/Contents/Resources/Assets.car

# Sign and refresh
xattr -cr /Applications/ClaudeWindow.app
codesign --force --deep --sign - /Applications/ClaudeWindow.app
touch /Applications/ClaudeWindow.app

# Reset Accessibility TCC (needed after re-signing)
tccutil reset Accessibility com.custom.ClaudeWindow 2>/dev/null || true

# Flush icon caches
sudo find /private/var/folders/ -name "com.apple.iconservices*" -exec rm -rf {} + 2>/dev/null || true
sudo rm -rf /Library/Caches/com.apple.iconservices.store 2>/dev/null || true
killall iconservicesd 2>/dev/null || true
killall Dock 2>/dev/null || true
killall Finder 2>/dev/null || true

echo ""
echo "Done! Installed /Applications/ClaudeWindow.app"
echo ""
echo "Post-install steps:"
echo "  1. Add ClaudeWindow to: System Settings > Privacy & Security > Accessibility"
echo "  2. Launch ClaudeWindow and allow Automation access to Finder when prompted."
