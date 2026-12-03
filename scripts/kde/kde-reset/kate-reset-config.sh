#!/usr/bin/env bash

# Usage:
#   ~/nixos/scripts/kde/kde-reset/kate-reset-config.sh
#
# Quit Kate first. Takes no arguments.
# This permanently deletes Kate data, so there is nothing to undo afterwards.

# Reset Kate to defaults
# Permanently deletes config, state, cache, sessions, metadata and trashed copies.
# Nothing is backed up.

# Exit on any:
#   - error
#   - unset variable
#   - failed pipe
set -euo pipefail

# Kate rewrites its config on exit, so refuse to run while it is open.
# On NixOS the process is named .kate-wrapped, so match both names.
if pgrep -x '\.?kate(-wrapped)?' > /dev/null 2>&1; then
    echo "Kate is running. Quit it first." >&2
    exit 1
fi

# Permanently delete one Kate file or folder.
# Skip paths that don't exist.
delete_kate_config_path() {
    local target=$1
    if [ -e "$target" ] || [ -L "$target" ]; then
        rm -rf -- "$target"
        echo "deleted: $target"
    fi
}

# Settings files in ~/.config, matched by the kate* prefix:
#   - katerc:                        main Kate settings (editor, appearance, toolbars)
#   - katevirc:                      Vi mode settings
#   - kate-externaltoolspluginrc:    external tools plugin settings
#   - kate/:                         plugin data
# Any other kate* file is picked up too.
for f in "$HOME"/.config/kate*; do
    delete_kate_config_path "$f"
done

# Delete:
#   - window state
#   - feedback settings
#   - toolbar customizations
#   - cache
#   - sessions and metadata
delete_kate_config_path "$HOME/.local/state/katestaterc"
delete_kate_config_path "$HOME/.local/state/UserFeedback.org.kde.kate"
delete_kate_config_path "$HOME/.local/share/kxmlgui5/kate"
delete_kate_config_path "$HOME/.cache/kate"
delete_kate_config_path "$HOME/.local/share/kate"

# Delete: session-restore data KDE keeps for Kate, e.g. ~/.config/session/kate_*
for f in "$HOME"/.config/session/kate_*; do
    delete_kate_config_path "$f"
done

# Delete: Trashed Kate files and their matching `.trashinfo` entries
for f in "$HOME"/.local/share/Trash/files/kate* "$HOME"/.local/share/Trash/info/kate*; do
    delete_kate_config_path "$f"
done

# Delete: the icon-only toolbar style that toolbar-style.nix sets in ~/.config/kdeglobals.
# Only these two keys are removed, the rest of kdeglobals stays.
if command -v kwriteconfig6 > /dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group "Toolbar style" --key ToolButtonStyle --delete
    kwriteconfig6 --file kdeglobals --group "Toolbar style" --key ToolButtonStyleOtherToolbars --delete
    echo "deleted: kdeglobals [Toolbar style] keys"
fi

echo "Kate reset complete."
