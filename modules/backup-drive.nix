{ ... }:

{
    # The ext4 partition used by System Settings > Backups, mounted at
    # /mnt/backup. It is found by label, so it survives device renames.
    # The label "ext4" must stay unique: do not give another partition
    # the same label.
    fileSystems."/mnt/backup" = {
        device = "/dev/disk/by-label/ext4";
        fsType = "ext4";
        options = [
            # A missing drive never stops the boot
            "nofail"
            "x-systemd.device-timeout=5s"

            # Mounted the first time something opens /mnt/backup, not during boot
            "x-systemd.automount"

            # Show it in Dolphin's Places panel
            "x-gvfs-show"
        ];
    };
}
