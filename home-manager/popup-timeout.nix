{ lib, kde, ... }:

{
    # How long a notification popup (including the "Copying" file-job popup) stays on screen.
    # The value is in milliseconds. The System Settings slider stops at 1 second, so this
    # key is set here instead. Plasma reads it when plasmashell starts, so a change shows up
    # after the next login (or: systemctl --user restart plasma-plasmashell.service).
    home.activation.popupTimeout = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "plasmanotifyrc" {
            Notifications = {
                PopupTimeout = 10;
            };
        }}
    '';
}
