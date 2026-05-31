#!/usr/bin/env bash
# start-webwallpaper.sh — compile WebWallpaper and register it as a login-time LaunchAgent.
# Re-run this script any time you edit WebWallpaper.swift to apply changes.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BINARY="$DIR/WebWallpaper"
LABEL="com.webwallpaper"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "→ Compiling…"
swiftc "$DIR/WebWallpaper.swift" \
    -O \
    -framework Cocoa \
    -framework WebKit \
    -framework Network \
    -o "$BINARY"

echo "→ Writing LaunchAgent to $PLIST"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${BINARY}</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>${DIR}/output.log</string>
    <key>StandardErrorPath</key>
    <string>${DIR}/error.log</string>
</dict>
</plist>
PLIST_EOF

echo "→ Loading LaunchAgent…"
# Stop any running instance first (ignore error if not running).
launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo ""
echo "✓ WebWallpaper is running."
echo "  Logs : $DIR/error.log"
echo "  To update: edit WebWallpaper.swift, then re-run ./start-webwallpaper.sh"
echo "  To remove: run ./stop-webwallpaper.sh"
