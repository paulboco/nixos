#!/usr/bin/env bash

# Usage:
#   ~/nixos/scripts/kde/kde-reset/konsole-reset-config.sh
#
# Run it from a TTY (Ctrl+Alt+F3) or another terminal app, not from Konsole.
# Quit Konsole first. Takes no arguments.
# This permanently deletes Konsole data, so there is nothing to undo afterwards.

# Reset Konsole to defaults
# Permanently deletes config, state, profiles, color schemes, bookmarks and trashed copies.
# Nothing is backed up.

# Exit on any:
#   - error
#   - unset variable
#   - failed pipe
set -euo pipefail

# Konsole rewrites its config on exit, so refuse to run while it is open.
# On NixOS the process is named .konsole-wrapped, and Linux cuts process names to 15 characters,
# so it shows up as .konsole-wrappe. Match both names, truncated or not.
if pgrep -x '\.?konsole(-wrappe.?)?' > /dev/null 2>&1; then
    echo "Konsole is running. Quit it first." >&2
    exit 1
fi

# Permanently delete one Konsole file or folder.
# Skip paths that don't exist.
delete_konsole_config_path() {
    local target=$1
    if [ -e "$target" ] || [ -L "$target" ]; then
        rm -rf -- "$target"
        echo "deleted: $target"
    fi
}

# Settings files in ~/.config, matched by the konsole* prefix:
#   - konsolerc:           main Konsole settings (window, tabs, search)
#   - konsolesshconfig:    SSH manager settings
# Any other konsole* file is picked up too.
for f in "$HOME"/.config/konsole*; do
    delete_konsole_config_path "$f"
done

# Delete:
#   - window state
#   - feedback settings
#   - custom shortcuts (a home-manager symlink, recreated when Home Manager next runs)
#   - cache
#   - profiles, color schemes and bookmarks
delete_konsole_config_path "$HOME/.local/state/konsolestaterc"
delete_konsole_config_path "$HOME/.local/state/UserFeedback.org.kde.konsole"
delete_konsole_config_path "$HOME/.local/share/kxmlgui5/konsole"
delete_konsole_config_path "$HOME/.cache/konsole"
delete_konsole_config_path "$HOME/.local/share/konsole"

# Delete: session-restore data KDE keeps for Konsole, e.g. ~/.config/session/konsole_*
for f in "$HOME"/.config/session/konsole_*; do
    delete_konsole_config_path "$f"
done

# Delete: Trashed Konsole files and their matching `.trashinfo` entries
for f in "$HOME"/.local/share/Trash/files/konsole* "$HOME"/.local/share/Trash/info/konsole*; do
    delete_konsole_config_path "$f"
done

# Delete: the icon-only toolbar style that toolbar-style.nix sets in ~/.config/kdeglobals.
# Only these two keys are removed, the rest of kdeglobals stays.
if command -v kwriteconfig6 > /dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group "Toolbar style" --key ToolButtonStyle --delete
    kwriteconfig6 --file kdeglobals --group "Toolbar style" --key ToolButtonStyleOtherToolbars --delete
    echo "deleted: kdeglobals [Toolbar style] keys"
fi

echo "Konsole reset complete."
