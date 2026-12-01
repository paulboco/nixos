#!/usr/bin/env bash

# Reset Kate to defaults
# Permanently deletes config, state, cache, sessions, metadata and trashed copies.
# Nothing is backed up.

# Exit on any:
#   - error
#   - unset variable
#   - failed pipe
set -euo pipefail

# Kate rewrites its config on exit, so refuse to run while it is open
if pgrep -x kate > /dev/null; then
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
delete_kate_config_path "$HOME/.local/state/katestaterc"
delete_kate_config_path "$HOME/.local/state/UserFeedback.org.kde.kate"
delete_kate_config_path "$HOME/.local/share/kxmlgui6/kate"
delete_kate_config_path "$HOME/.cache/kate"

# Delete: Trashed Kate files and their matching `.trashinfo` entries
for f in "$HOME"/.local/share/Trash/files/kate* "$HOME"/.local/share/Trash/info/kate*; do
    delete_kate_config_path "$f"
done

# Delete: sessions and metadata, but keep this script
if [ -d "$HOME/.local/share/kate" ]; then
    while IFS= read -r -d '' f; do
        delete_kate_config_path "$f"
    done < <(find "$HOME/.local/share/kate" -mindepth 1 -maxdepth 1 ! -name reset-config.sh -print0)
fi

echo "Kate reset complete."
