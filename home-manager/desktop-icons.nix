{ lib, kde, ... }:

{
    # Desktop icons (Folder View) live in the desktop containment's [General] group,
    # and the containment id differs per machine. So this asks the running plasmashell
    # to write the keys through its scripting D-Bus API (kde.runPlasmaScript).
    #
    # Needs a running Plasma session. If plasmashell is not up (first boot, SSH rebuild),
    # the step is skipped. Then run
    # "sudo systemctl restart home-manager-paulboco.service" from the desktop.
    home.activation.desktopIconSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.runPlasmaScript ''
            var all = desktops();
            for (var i = 0; i < all.length; i++) {
                var d = all[i];

                // Only touch desktops that show icons (Folder View), not an empty desktop
                if (d.type !== "org.kde.plasma.folder" || d.screen < 0) continue;

                d.currentConfigGroup = ["General"];

                // Icons > Sorting: Unsorted
                // (stops Plasma re-sorting, so a dragged icon stays where it is dropped)
                // Values: -1 Unsorted, 0 Name, 1 Size, 2 Type, 3 Date
                d.writeConfig("sortMode", -1);

                // Icons > Arrangement: Columns
                // (new icons fill a column top to bottom, then start the next column)
                // Values: 0 Rows, 1 Columns
                d.writeConfig("arrangement", 1);

                // Icons > Arrangement: align to the left edge
                // (new icons start in the left-most column)
                // Values: 0 Left, 1 Right
                d.writeConfig("alignment", 0);

                // Icons > Lock in place: off
                // (icons can be dragged to a new position)
                d.writeConfig("locked", false);
            }
        ''}
    '';
}
