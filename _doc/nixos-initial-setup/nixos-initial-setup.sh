#!/usr/bin/env bash

# First-time setup on a fresh NixOS install:
#     1. clones the config (main)
#     2. links it to /etc/nixos
#     3. offers to run the first rebuild

set -e

# The NixOS release this config is written for.
# Change it when the config moves to a new release.
wanted_release="26.11"

installed=$(nixos-version | cut -d. -f1,2)

if [ "$installed" != "$wanted_release" ]; then
    cat >&2 <<MSG
IMPORTANT: this config is written for NixOS $wanted_release, but
this system is NixOS $installed.

A config for another release builds a broken setup.
For example, the login screen falls back to SDDM's own blue theme.
Install again from a $wanted_release image.
Stopping.
MSG
    exit 1
fi

# Git is not installed on a fresh system, so run these steps in a
# temporary shell that provides it. One nix-shell call does both:
#     1. sets the global git identity (email, then name)
#     2. clones the config into ~/nixos
nix-shell -p git --run '
    git config --global user.email \
        601397+paulboco@users.noreply.github.com
    git config --global user.name paulboco
    git clone https://github.com/paulboco/nixos ~/nixos
'

cd ~/nixos

# The release the config is written for is its system.stateVersion.
# Read it from configuration.nix, e.g. system.stateVersion = "26.11"
version_re='[0-9]{2}\.[0-9]{2}'
wanted=$(
    grep -oE "system\.stateVersion = \"$version_re\"" configuration.nix \
        | grep -oE "$version_re" \
        || true
)
if [ -z "$wanted" ]; then
    echo "Could not read system.stateVersion from ~/nixos/configuration.nix." >&2
    echo "Stopping." >&2
    exit 1
fi
if [ "$wanted" != "$installed" ]; then
    echo >&2
    echo "This config is written for NixOS $wanted." >&2
    echo "This system is NixOS $installed." >&2
    echo "Install again from a $wanted image." >&2
    echo "~/nixos was cloned but /etc/nixos is untouched." >&2
    exit 1
fi

# Hand the clone over to the system as its config:
#     1. keep this machine's generated hardware config (the repo has none)
#     2. move the stock /etc/nixos aside as a backup (/etc/nixos.bak)
#     3. point /etc/nixos at the clone so nixos-rebuild finds it
#     4. list the clone to show the result
cp /etc/nixos/hardware-configuration.nix hardware-configuration.nix
sudo mv /etc/nixos /etc/nixos.bak
sudo ln -s ~/nixos /etc/nixos
ls -la ~/nixos
echo "Setup complete. Ready to rebuild."

# Offer the first rebuild. Only y or Y (or yes) runs it; anything else,
# including just pressing Enter, skips it. If input is closed (no
# terminal), `read` fails and the answer defaults to n, so the script
# never rebuilds unattended. set -e does not trip on the `|| answer=n`.
read -r -p "Rebuild now? [y/N] " answer || answer=n
case "$answer" in
    [Yy]*)
        sudo nixos-rebuild switch
        ;;
    *)
        echo "Skipped. Run: sudo nixos-rebuild switch"
        ;;
esac
