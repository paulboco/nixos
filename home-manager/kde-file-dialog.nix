{ lib, kde, ... }:

{
    # KDE's file dialog (the one Chromium, Firefox and GTK apps get through
    # xdg-desktop-portal-kde) keeps its own "show hidden files" setting in the
    # [KFileDialog Settings] group of ~/.config/kdeglobals. It is separate from Dolphin's
    # setting in dolphin.nix, so a fresh install shows no hidden files in the picker.
    #
    # Only this key is written. The dialog still saves its other settings (sort, view style)
    # there. The dialog rewrites the key when it closes, so toggling hidden files off with
    # Alt+. lasts until the next reboot, or the next rebuild that changes the Home Manager config.
    home.activation.kdeFileDialogSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kdeglobals" {
            "KFileDialog Settings" = {
                # Show hidden files in every KDE file dialog
                "Show hidden files" = true;
            };
        }}
    '';
}
