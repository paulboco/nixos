{ config, lib, kde, ... }:

let
    # Folders left out of the backup, relative to the home folder:
    # Kup's state folder, caches, the trash, Baloo's search index and the sops age key.
    excluded = [
        ".local/state"
        ".cache"
        ".local/share/Trash"
        ".local/share/baloo"
        ".config/sops"
    ];
in
{
    # The Kup backup plan shown in System Settings > Backups.
    # The package (kdePackages.kup, rsync, bup) is in modules/user-packages.nix and the
    # drive is mounted by modules/backup-drive.nix.
    #
    # Declared here: the plan itself, which is one versioned (bup) plan of /home.
    # The repository lives in the hidden folder /mnt/ext4/backups/.bup, so the top level of the
    # drive stays free.
    # Not declared: Kup's own bookkeeping (last backup time and size, free space, usage time).
    # Kup writes those after each backup and they are left alone.
    #
    # Writes only the keys below, other keys in kuprc keep working.
    # The keys are reapplied on every activation, so changes made in System Settings > Backups
    # are reset at the next reboot, or at
    # the next rebuild that changes the Home Manager config. To change the plan, edit this file.
    #
    # Each key is the same one Kup writes to ~/.config/kuprc. A second plan would be "Plan/2",
    # with "Number of backups" set to 2.
    home.activation.kupBackupPlan = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kuprc" {
            "Kup settings" = {
                "Backups enabled" = true;
                "Number of backups" = 1;
            };

            "Plan/1" = {
                Description = "PBC Backup";

                # Backup destination
                #     This setup uses type 0.
                #     Destination type:
                #         0 - folder path on a mounted file system (internal or external drive)
                #         1 - removable drive, recognized by its UUID
                #     Either type can use the drive root if you can write to it. The bup files
                #     then sit at the top level of the drive instead of inside .bup.
                "Destination type" = 0;
                "Filesystem destination path" = "file:///mnt/ext4/backups/.bup";

                # What to back up
                #     Show hidden folders only affects the folder tree in System Settings.
                #     Paths included and excluded are comma-separated folder lists.
                #     Included: the encrypted Plasma Vault folder, not the unlocked one next to it.
                #     Excluded: the folders listed at the top of this file.
                "Show hidden folders" = true;
                "Paths included" = "/home,/mnt/ext4/vaults/pbc-vault.enc";
                "Paths excluded" = lib.concatMapStringsSep "," (p: "${config.home.homeDirectory}/${p}") excluded;

                # The schedule
                #     Schedule type:
                #         0 - manual
                #         1 - at a fixed interval
                #         2 - after a number of hours of active use ("Usage limit", default 25)
                #     Schedule interval unit (for type 1):
                #         0 - minutes
                #         1 - hours
                #         2 - days
                #         3 - weeks
                #     "Schedule interval" is the number of units. Not set here, default 1.
                "Schedule type" = 1;
                "Schedule interval unit" = 2;
            };
        }}
    '';
}
