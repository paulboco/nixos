#!/usr/bin/env bash

# Usage:
#   ~/nixos/scripts/kde/kde-reset/dolphin-reset-config.sh
#
# Quit Dolphin first. Takes no arguments.
# This permanently deletes Dolphin data, so there is nothing to undo afterwards.

# Reset Dolphin to defaults
# Permanently deletes config, state, cache, view settings and trashed copies.
# Nothing is backed up.

# Exit on any:
#   - error
#   - unset variable
#   - failed pipe
set -euo pipefail

# Dolphin rewrites its config on exit, so refuse to run while it is open.
# On NixOS the process is named .dolphin-wrapped, and Linux cuts process names to 15 characters,
# so it shows up as .dolphin-wrappe. Match both names, truncated or not.
if pgrep -x '\.?dolphin(-wrappe.?)?' > /dev/null 2>&1; then
    echo "Dolphin is running. Quit it first." >&2
    exit 1
fi

# Permanently delete one Dolphin file or folder.
# Skip paths that don't exist.
delete_dolphin_config_path() {
    local target=$1
    if [ -e "$target" ] || [ -L "$target" ]; then
        rm -rf -- "$target"
        echo "deleted: $target"
    fi
}

# Settings files in ~/.config, matched by the dolphin* prefix:
#   - dolphinrc:    main Dolphin settings (general, view modes, toolbars)
# Any other dolphin* file is picked up too.
for f in "$HOME"/.config/dolphin*; do
    delete_dolphin_config_path "$f"
done

# Delete:
#   - window state
#   - feedback settings
#   - toolbar customizations (a home-manager symlink, recreated when Home Manager next runs)
#   - cache
#   - view settings, including the common display style and per-folder settings
delete_dolphin_config_path "$HOME/.local/state/dolphinstaterc"
delete_dolphin_config_path "$HOME/.local/state/UserFeedback.org.kde.dolphin"
delete_dolphin_config_path "$HOME/.local/share/kxmlgui5/dolphin"
delete_dolphin_config_path "$HOME/.cache/dolphin"
delete_dolphin_config_path "$HOME/.local/share/dolphin"

# Delete: session-restore data KDE keeps for Dolphin, e.g. ~/.config/session/dolphin_*
for f in "$HOME"/.config/session/dolphin_*; do
    delete_dolphin_config_path "$f"
done

# Delete: Trashed Dolphin files and their matching `.trashinfo` entries
for f in "$HOME"/.local/share/Trash/files/dolphin* "$HOME"/.local/share/Trash/info/dolphin*; do
    delete_dolphin_config_path "$f"
done

# Delete: the icon-only toolbar style that toolbar-style.nix sets in ~/.config/kdeglobals.
# Only these two keys are removed, the rest of kdeglobals stays.
if command -v kwriteconfig6 > /dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group "Toolbar style" --key ToolButtonStyle --delete
    kwriteconfig6 --file kdeglobals --group "Toolbar style" --key ToolButtonStyleOtherToolbars --delete
    echo "deleted: kdeglobals [Toolbar style] keys"
fi

echo "Dolphin reset complete."
