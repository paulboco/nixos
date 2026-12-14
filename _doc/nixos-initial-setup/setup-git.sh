#!/usr/bin/env bash

# Asks which branch to clone. Press Enter for the default branch (main).
set -e

read -r -p "Branch to clone [Enter for the default branch]: " branch || branch=""

# The branch name is pasted into a command string below, so allow only safe characters.
branch_arg=""
if [ -n "$branch" ]; then
    case "$branch" in
        *[!A-Za-z0-9._/-]*)
            echo "Invalid branch name: $branch" >&2
            exit 1
            ;;
    esac
    branch_arg="--branch $branch"
fi

nix-shell -p git --run "git config --global user.email 601397+paulboco@users.noreply.github.com && git config --global user.name paulboco && git clone $branch_arg https://github.com/paulboco/nixos ~/nixos"

cd ~/nixos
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
