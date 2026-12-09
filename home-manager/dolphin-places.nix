{ lib, pkgs, ... }:

let
    # Entries to hide from the Places panel in Dolphin's left pane.
    # "~/..." is a folder under the home directory, anything else is matched as a URL.
    hiddenPlaces = [
        "~/Documents"
        "~/Music"
        "~/Pictures"
        "~/Videos"
        "trash:/"
    ];
in
{
    # The Places panel is stored in ~/.local/share/user-places.xbel, which Dolphin keeps
    # rewriting (devices, bookmarks, ...), so it is not a home.file. KDE cannot delete a default
    # entry, only hide it, so dolphin-places.py sets the hidden flag on the listed entries.
    #
    # The same list is used by every KDE file dialog, so the entries are hidden there too.
    #
    # Only hides, it never unhides. Removing a line above does not bring the entry back,
    # right-click the Places panel and tick "Show Hidden Places" for that.
    #
    # If Dolphin is open during the rebuild, it keeps showing the old list until it is restarted.
    # If the file does not exist yet (Dolphin never ran), the step does nothing,
    # start Dolphin once and rebuild again.
    home.activation.dolphinPlaces = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${pkgs.python3}/bin/python3 -I ${./dolphin-places.py} ${lib.escapeShellArgs hiddenPlaces}
    '';
}
