{ ... }:

{
    # The ext4 partition used by System Settings > Backups, mounted at
    # /mnt/backup. It is found by label, so it survives device renames.
    # The label "ext4" must stay unique: do not give another partition
    # the same label.
    #
    # Windows cannot read ext4, but it still assigns a drive letter to the
    # partition and offers to format it. Never format it from Windows.
    # To hide it from File Explorer, run this in an Administrator
    # PowerShell (check the disk and partition numbers with Get-Partition
    # first, since Windows can renumber disks):
    #     Remove-PartitionAccessPath -DiskNumber 4 -PartitionNumber 3 -AccessPath "F:\"
    # It only removes the drive letter. The data is untouched. Repeat it if
    # the letter ever returns.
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
