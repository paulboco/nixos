# One-time cleanup: Plasma Keyboard was removed, so clear the virtual keyboard choice
# (System Settings > Keyboard > Virtual Keyboard) that pointed at it.
# Deletes only the InputMethod key from the [Wayland] group, other settings in kwinrc stay.
# KWin reads it at startup, so log out and in after the rebuild.
# This file can be deleted after one rebuild and one login. Also remove its import in home-manager.nix.
{ lib, pkgs, ... }:

{
    home.activation.virtualKeyboardReset = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        kw="${pkgs.kdePackages.kconfig}/bin/kwriteconfig6"

        run "$kw" --file kwinrc --group Wayland --key InputMethod --delete
    '';
}
