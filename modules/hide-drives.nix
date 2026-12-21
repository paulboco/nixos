{ ... }:

{
    # Allowlist: only ext4, exFAT, FAT32 (vfat) and iso9660 are visible to
    # udisks (Dolphin, click-to-mount). Everything else, notably NTFS, is
    # hidden so Windows never sees volumes flagged as dirty. To access a
    # hidden drive, mount it by hand or declare a mount.
    services.udev.extraRules = ''
        SUBSYSTEM=="block", ENV{ID_FS_TYPE}!="", ENV{ID_FS_TYPE}!="ext4", ENV{ID_FS_TYPE}!="exfat", ENV{ID_FS_TYPE}!="vfat", ENV{ID_FS_TYPE}!="iso9660", ENV{UDISKS_IGNORE}="1"
    '';
}
