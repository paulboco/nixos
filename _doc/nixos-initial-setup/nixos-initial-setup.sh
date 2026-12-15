#!/usr/bin/env bash

# First-time setup on a fresh NixOS install: clones the config (main), links it to /etc/nixos
# and offers to run the first rebuild.
set -e

installed=$(nixos-version | cut -d. -f1,2)

cat <<MSG
IMPORTANT: this config is written for one NixOS release, and the installer image you installed
from must be that same release. This system is NixOS $installed.

A config for another release builds a broken setup (for example, the login screen falls back
to SDDM's own blue theme). If the release is wrong, stop here and install again from the
right image. This script will not continue when the releases do not match.

MSG

# The release is required. Keep asking until it looks like a release, like 26.11.
while true; do
    if ! read -r -p "NixOS release of the installer image you used (like $installed): " release; then
        echo >&2
        echo "No input, stopping." >&2
        exit 1
    fi
    if [[ "$release" =~ ^[0-9]{2}\.[0-9]{2}$ ]]; then
        break
    fi
    echo "A release is required, written like $installed." >&2
done

if [ "$release" != "$installed" ]; then
    echo >&2
    echo "This system is NixOS $installed, but you entered $release." >&2
    echo "Check which image you installed from. Stopping." >&2
    exit 1
fi

nix-shell -p git --run "git config --global user.email 601397+paulboco@users.noreply.github.com && git config --global user.name paulboco && git clone https://github.com/paulboco/nixos ~/nixos"

cd ~/nixos

# The release the config is written for is its system.stateVersion.
wanted=$(grep -oE 'system\.stateVersion = "[0-9]{2}\.[0-9]{2}"' configuration.nix | grep -oE '[0-9]{2}\.[0-9]{2}' || true)
if [ -z "$wanted" ]; then
    echo "Could not read system.stateVersion from ~/nixos/configuration.nix. Stopping." >&2
    exit 1
fi
if [ "$wanted" != "$installed" ]; then
    echo >&2
    echo "This config is written for NixOS $wanted, but this system is NixOS $installed." >&2
    echo "Install again from a $wanted image. ~/nixos was cloned but /etc/nixos is untouched." >&2
    exit 1
fi

cp /etc/nixos/hardware-configuration.nix hardware-configuration.nix
sudo mv /etc/nixos /etc/nixos.bak
sudo ln -s ~/nixos /etc/nixos
ls -la ~/nixos

echo "Setup complete. Ready to rebuild."

read -r -p "Rebuild now? [y/N] " answer || answer=n
case "$answer" in
    [Yy]*)
        sudo nixos-rebuild switch
        ;;
    *)
        echo "Skipped. Run: sudo nixos-rebuild switch"
        ;;
esac
