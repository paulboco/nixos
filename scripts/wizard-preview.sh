#!/usr/bin/env bash
# Preview the first-login wizard from the files in this repo, without a rebuild.
# Saved changes to the pages (*.html, style.css) show up in the open window.
# Restart it after changing first-login-wizard.py.
#
# Usage: bash ~/nixos/scripts/wizard-preview.sh
set -euo pipefail

repo=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
export WIZARD="$repo/home-manager/first-login-wizard.py"
export PAGES="$repo/home-manager/first-login-wizard"

# "true" stands in for the setup script
exec nix-shell -p 'python3.withPackages (ps: [ ps.pyside6 ])' \
    --run 'python3 -B "$WIZARD" true "$PAGES" --preview'
