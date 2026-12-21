{ ... }:

{
    # The exFAT partition shared with Windows, mounted at /mnt/shared.
    # It is found by label, because the volume serial number (the UUID) of an exFAT partition
    # changes whenever it is reformatted. The label "exFAT" is the only one of its name,
    # so do not rename it, and do not give another partition the same label.
    fileSystems."/mnt/shared" = {
        device = "/dev/disk/by-label/exFAT";
        fsType = "exfat";
        options = [
            "uid=1000"
            "gid=100"

            # A missing or dirty drive never stops the boot
            "nofail"
            "x-systemd.device-timeout=5s"

            # Mounted the first time something opens /mnt/shared, not during boot
            "x-systemd.automount"

            # Show it in Dolphin's Places panel
            "x-gvfs-show"
        ];
    };
}
