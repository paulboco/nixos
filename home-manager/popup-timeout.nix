{ lib, kde, ... }:

{
    # Turns notifications off for good: Do Not Disturb with an end date far in the future,
    # and the popup timeout at 1 ms for anything that still gets through.
    # Plasma reads these when plasmashell starts, so a change shows up after the next login
    # (or: systemctl --user restart plasma-plasmashell.service).
    home.activation.popupTimeout = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "plasmanotifyrc" {
            DoNotDisturb = {
                # System Settings > Notifications > Do Not Disturb. The value is a date,
                # so it has to be far away or the setting runs out.
                Until = "2099,12,31,23,59,59.000";
                NotificationSoundsMuted = true;
            };

            Notifications = {
                # Milliseconds. The settings slider stops at 1 second.
                PopupTimeout = 1;
            };
        }}
    '';
}
