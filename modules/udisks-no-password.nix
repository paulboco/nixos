{ ... }:

{
    # Mount fixed drives from Dolphin without a password prompt. By default
    # udisks asks polkit for admin authentication to mount a drive that is
    # listed in fstab (filesystem-fstab) or is a system drive
    # (filesystem-mount-system). This allows both for local, active
    # sessions of users in the wheel group.
    # NTFS drives stay unmountable, because modules/hide-drives.nix makes
    # udisks ignore them.
    security.polkit.extraConfig = ''
        polkit.addRule(function(action, subject) {
            if ((action.id == "org.freedesktop.udisks2.filesystem-fstab" ||
                 action.id == "org.freedesktop.udisks2.filesystem-mount-system") &&
                subject.local && subject.active && subject.isInGroup("wheel")) {
                return polkit.Result.YES;
            }
        });
    '';
}
