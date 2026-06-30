#!/bin/bash
# Installs litra-webcam-trigger, checks/installs dependencies, and can
# auto-configure OverSight to call it.
#
# Usage:
#   ./install.sh                      # install script + check deps
#   ./install.sh --configure          # also point OverSight at the script
#   LITRA_TRIGGER_DIR=~/.local/bin ./install.sh   # custom install location
#
# Everything is path-agnostic: deps are resolved through your own shell, and
# OverSight is told the absolute install path, so it keeps working across
# macOS / Node upgrades and however you install Node.
set -euo pipefail

OVERSIGHT_BUNDLE_ID="com.objective-see.OverSight"
INSTALL_DIR="${LITRA_TRIGGER_DIR:-$HOME/bin}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$INSTALL_DIR/litra-webcam-trigger"
CONFIGURE=0
[[ "${1:-}" == "--configure" ]] && CONFIGURE=1

# Run a command through a login+interactive shell, the same way the trigger
# does at runtime, so dependency checks see the PATH you actually use.
login_shell_run() {
    TERM=dumb "${SHELL:-/bin/zsh}" -i -l -c "$1"
}

# --- platform guard -------------------------------------------------------
if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This integration is macOS only (OverSight is a macOS app). Aborting."
    exit 1
fi

# --- install the script ---------------------------------------------------
mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/litra-webcam-trigger" "$DEST"
chmod +x "$DEST"
echo "Installed: $DEST"
echo

# --- dependency: OverSight ------------------------------------------------
if [[ ! -d "/Applications/OverSight.app" ]]; then
    if command -v brew >/dev/null 2>&1; then
        echo "OverSight not found. Installing via Homebrew..."
        brew install --cask oversight
    else
        echo "OverSight not found. Install it with:"
        echo "  brew install --cask oversight"
        echo "  (or download from https://objective-see.org/products/oversight.html)"
        echo
    fi
fi

# --- dependency: litra CLI (resolved through your login shell) ------------
if ! login_shell_run 'command -v litra-on' >/dev/null 2>&1; then
    if login_shell_run 'command -v npm' >/dev/null 2>&1; then
        echo "litra CLI not found. Installing globally via npm..."
        login_shell_run 'npm install -g litra'
    else
        echo "litra CLI not found and no npm available."
        echo "Install Node (e.g. 'brew install node' or via asdf/nvm/fnm), then:"
        echo "  npm install -g litra"
        echo
    fi
fi

# --- optionally configure OverSight ---------------------------------------
if [[ "$CONFIGURE" == "1" ]]; then
    echo "Configuring OverSight to run the trigger..."
    # Quit first so OverSight doesn't overwrite our prefs with its in-memory
    # copy when it exits, then write, then relaunch. `osascript quit` is
    # async (it just posts the Apple Event), so wait for the process to
    # actually exit before writing -- a fixed sleep can race the pref flush.
    osascript -e "quit app id \"$OVERSIGHT_BUNDLE_ID\"" >/dev/null 2>&1 || true
    for _ in $(seq 1 50); do
        pgrep -x OverSight >/dev/null 2>&1 || break
        sleep 0.2
    done
    defaults write "$OVERSIGHT_BUNDLE_ID" executeAction     -bool true
    defaults write "$OVERSIGHT_BUNDLE_ID" executeActionArgs -bool true
    defaults write "$OVERSIGHT_BUNDLE_ID" executePath       -string "$DEST"
    open -a OverSight >/dev/null 2>&1 || true
    echo "Done. OverSight will now run: $DEST"
else
    echo "Next step: in OverSight -> Preferences, enable \"execute action\","
    echo "enable passing arguments, and set the path to:"
    echo "  $DEST"
    echo
    echo "Or re-run with --configure to set this up automatically."
fi
