#!/usr/bin/env bash
# uninstall.sh — stop WebWallpaper and remove the LaunchAgent.
# Source files and the compiled binary are left in place.
set -euo pipefail

LABEL="com.webwallpaper"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "→ Stopping WebWallpaper…"
launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true

echo "→ Removing LaunchAgent plist…"
rm -f "$PLIST"

echo ""
echo "✓ WebWallpaper has been stopped and removed from login items."
echo "  Source files remain in this directory."
echo "  Run ./install.sh to reinstall."
