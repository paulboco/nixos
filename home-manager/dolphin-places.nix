{ lib, pkgs, ... }:

let
    # Things to hide from Dolphin's left pane.
    #   "~/..."          a folder under the home directory
    #   "trash:/"        anything else is matched as a URL
    #   "group:Remote"   a whole section, with all of its entries
    # Section names: Places, Remote, RecentlySaved, SearchFor, Devices, RemovableDevices, Tags.
    # (On screen they read Places, Remote, Recent, Search For, Devices, Removable Devices, Tags.)
    hiddenPlaces = [
        "~/Documents"
        "~/Music"
        "~/Pictures"
        "~/Videos"
        "trash:/"
        "recentlyused:/locations"
        "group:Remote"
    ];

    # Entries to add to the Places panel, each placed directly under the "after" entry.
    # "icon" is a name from the icon theme.
    addedPlaces = [
        { path = "~/nixos"; after = "~/Downloads"; title = "nixos"; icon = "folder"; }
    ];
in
{
    # The Places panel is stored in ~/.local/share/user-places.xbel, which Dolphin keeps
    # rewriting (devices, bookmarks, ...), so it is not a home.file. KDE cannot delete a default
    # entry or section, only hide it, so dolphin-places.py sets the hidden flag on the listed items.
    #
    # The same list is used by every KDE file dialog, so the items are hidden there too.
    #
    # addedPlaces adds entries. An entry already in the file is left alone, so changing its
    # title or icon here does not update it, and removing it here does not remove it.
    #
    # Only hides, it never unhides. Removing a line above does not bring the item back.
    # Right-click the Places panel and tick "Show Hidden Places", then right-click the entry
    # or the section header and untick its hide option.
    #
    # If Dolphin is open during the rebuild, it keeps showing the old list until it is restarted.
    # If the file does not exist yet (Dolphin never ran), the step does nothing,
    # start Dolphin once, then run "sudo systemctl restart home-manager-paulboco.service".
    home.activation.dolphinPlaces = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${pkgs.python3}/bin/python3 -I ${./dolphin-places.py} --add ${lib.escapeShellArg (builtins.toJSON addedPlaces)} ${lib.escapeShellArgs hiddenPlaces}
    '';
}
