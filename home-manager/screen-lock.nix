{ lib, kde, ... }:

{
    # Writes only the keys below, other settings in kscreenlockerrc and System Settings keep working.
    # Both keys are in the [Daemon] group of ~/.config/kscreenlockerrc.
    home.activation.screenLockSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kscreenlockerrc" {
            Daemon = {
                # Screen Locking > Lock screen automatically: Never
                Autolock = false;
                Timeout = 0;

                # Screen Locking > Lock screen automatically: After waking from sleep (off)
                LockOnResume = false;
            };
        }}
    '';
}