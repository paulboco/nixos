#!/usr/bin/env bash

# Usage:
#   ~/nixos/scripts/kde/kde-reset.sh
#
# Run it from a TTY (Ctrl+Alt+F3), not from the graphical session.
# Quit Kate, Dolphin and Konsole first, but stay logged in to the graphical session.
# Takes no arguments.
# See kde-reset/README.md for more details.

# Reset Kate, Dolphin and Konsole to defaults, then rebuild and restart Home Manager so Nix re-applies its settings.
# Permanently deletes app data. Nothing is backed up.

# Exit on any:
#   - error
#   - unset variable
#   - failed pipe
set -euo pipefail

# The reset scripts live in the kde-reset folder next to this script
script_dir=$(dirname "$(readlink -f "$0")")

# Refuse to run outside a TTY, where /dev/tty3 and the like are the terminal names.
# Konsole and other graphical terminals show up as /dev/pts/N.
tty_name=$(tty 2> /dev/null || true)
case "$tty_name" in
    /dev/tty[0-9]*)
        ;;
    *)
        echo "Run this from a TTY (Ctrl+Alt+F3), not from the graphical session." >&2
        exit 1
        ;;
esac

# Run the three reset scripts.
# Stop at the first failure, so a failed reset never leads to a rebuild.
"$script_dir/kde-reset/kate-reset-config.sh"
"$script_dir/kde-reset/dolphin-reset-config.sh"
"$script_dir/kde-reset/konsole-reset-config.sh"

# Rebuild, then re-apply the settings declared in Nix. A rebuild alone does not restart
# Home Manager when its config is unchanged, so restart its service too.
sudo nixos-rebuild switch
sudo systemctl restart "home-manager-$(id -un).service"

# Tell the user how to get back to the graphical session
echo
echo "Done. Press Ctrl+Alt+F2 to return to the graphical session."
echo "If nothing happens, try Ctrl+Alt+F1."
