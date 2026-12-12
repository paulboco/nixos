# Select Plasma Keyboard as the virtual keyboard (System Settings > Keyboard >
# Virtual Keyboard). Writes only this key, other settings in kwinrc keep working.
# KWin reads it at startup, so log out and in after the first rebuild.
{ lib, pkgs, ... }:

{
    home.activation.virtualKeyboard = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        kw="${pkgs.kdePackages.kconfig}/bin/kwriteconfig6"

        run "$kw" --file kwinrc --group Wayland --key InputMethod \
            "/run/current-system/sw/share/applications/org.kde.plasma.keyboard.desktop"
    '';
}
