#!/usr/bin/env bash

# Usage:
#   ~/nixos/scripts/kate/tests/test-kate-reset-config.sh [path/to/kate-reset-config.sh]
#
# Tests the Kate reset script against a fake home directory.
# Your real files are never touched.
# Defaults to ../kate-reset-config.sh, relative to this file.
# Quit Kate first.
# Exits 0 if only the expected files remain, 1 otherwise.

# Exit on any:
#   - error
#   - unset variable
#   - failed pipe
set -euo pipefail

script="${1:-$(dirname "$(readlink -f "$0")")/../kate-reset-config.sh}"

if [ ! -f "$script" ]; then
    echo "Script not found: $script" >&2
    exit 1
fi

# Create the fake home and always remove it on exit
fake=$(mktemp -d)
trap 'rm -rf "$fake"' EXIT

# Sample Kate files, plus files the script must leave alone
mkdir -p "$fake/.config/kate" "$fake/.cache/kate" "$fake/.local/state" \
    "$fake/.local/share/kate" "$fake/.local/share/Trash/files" "$fake/.local/share/Trash/info"

touch "$fake/.config/katerc" "$fake/.config/katevirc" "$fake/.config/kate-externaltoolspluginrc" \
    "$fake/.config/kdeglobals" \
    "$fake/.local/state/katestaterc" "$fake/.local/state/UserFeedback.org.kde.kate" "$fake/.local/state/other" \
    "$fake/.local/share/kate/anonymous.katesession" \
    "$fake/.local/share/Trash/files/katerc" "$fake/.local/share/Trash/info/katerc.trashinfo"

echo "--- before"
(cd "$fake" && find . -type f | sort)

# Run the script with the fake home
echo "--- running script"
HOME="$fake" bash "$script"

echo "--- after"
actual=$(cd "$fake" && find . -type f | sort)
echo "$actual"

# Only these files should survive
expected=$(printf '%s\n' \
    ./.config/kdeglobals \
    ./.local/state/other | sort)

echo "---"
if [ "$actual" = "$expected" ] \
    && [ ! -e "$fake/.config/kate" ] \
    && [ ! -e "$fake/.cache/kate" ] \
    && [ ! -e "$fake/.local/share/kate" ]; then
    echo "PASS"
else
    echo "FAIL: expected only:"
    echo "$expected"
    exit 1
fi
