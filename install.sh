#!/bin/bash
# Installs litra-webcam-trigger and checks dependencies.
# Usage: ./install.sh [target-dir]   (defaults to ~/bin)
set -e

TARGET_DIR="${1:-$HOME/bin}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$TARGET_DIR"
cp "$SCRIPT_DIR/litra-webcam-trigger" "$TARGET_DIR/"
chmod +x "$TARGET_DIR/litra-webcam-trigger"

echo "Installed: $TARGET_DIR/litra-webcam-trigger"
echo

if ! command -v litra-on >/dev/null 2>&1 \
   && [[ ! -x /opt/homebrew/bin/litra-on ]] \
   && [[ ! -x /usr/local/bin/litra-on ]]; then
    echo "litra CLI not found. Install it with: npm install -g litra"
    echo
fi

if [[ ! -d "/Applications/OverSight.app" ]]; then
    echo "OverSight.app not found in /Applications."
    echo "Download it from: https://objective-see.org/products/oversight.html"
    echo
fi

echo "Next step: open OverSight -> Preferences, enable the execute-action option,"
echo "and set the path to:"
echo "  $TARGET_DIR/litra-webcam-trigger"
