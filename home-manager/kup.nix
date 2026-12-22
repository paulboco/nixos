{ lib, kde, ... }:

{
    # The Kup backup plan shown in System Settings > Backups.
    # The package (kdePackages.kup, rsync, bup) is in modules/user-packages.nix and the
    # drive is mounted by modules/backup-drive.nix.
    #
    # Declared here: the plan itself, which is one versioned (bup) plan of /home.
    # The repository lives in the hidden folder /mnt/backup/.bup, so the top level of the
    # drive stays free.
    # Not declared: Kup's own bookkeeping (last backup time and size, free space, usage time).
    # Kup writes those after each backup and they are left alone.
    #
    # Writes only the keys below, other keys in kuprc keep working.
    # The keys are reapplied on every activation, so changes made in System Settings > Backups
    # are reset at the next switch. To change the plan, edit this file.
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

                # 0 is a folder on the local file system (an external drive counts as one)
                "Destination type" = 0;
                "Filesystem destination path" = "file:///mnt/backup/.bup";

                "Paths included" = "/home";
                "Show hidden folders" = true;

                # The schedule as set in System Settings > Backups
                "Schedule type" = 1;
                "Schedule interval unit" = 2;
            };
        }}
    '';
}
