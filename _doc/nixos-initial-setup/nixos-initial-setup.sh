#!/usr/bin/env bash

# First-time setup on a fresh NixOS install: clones the config (main), links it to /etc/nixos
# and offers to run the first rebuild.
set -e

# The NixOS release this config is written for. Change it when the config moves to a new release.
wanted_release="26.11"

installed=$(nixos-version | cut -d. -f1,2)

if [ "$installed" != "$wanted_release" ]; then
    cat >&2 <<MSG
IMPORTANT: this config is written for NixOS $wanted_release, but this system is NixOS $installed.

A config for another release builds a broken setup (for example, the login screen falls back
to SDDM's own blue theme). Install again from a $wanted_release image. Stopping.
MSG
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
