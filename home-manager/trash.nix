{ config, lib, pkgs, kde, ... }:

let
    desktopDir = "${config.home.homeDirectory}/Desktop";
    linkFile = "${desktopDir}/trash.desktop";

    # Same keys as KDE's own trash.desktop. Icon is shown when the Trash has files,
    # EmptyIcon when it is empty, and Plasma switches between them on its own.
    trashLink = pkgs.writeText "trash.desktop" ''
        [Desktop Entry]
        Type=Link
        Name=Trash
        URL=trash:/
        Icon=user-trash-full
        EmptyIcon=user-trash
        OnlyShowIn=KDE;
    '';
in
{
    # Puts a Trash icon in the top-left slot of the Desktop (Folder View).
    #
    # The link is copied in as a real file, not a home.file symlink, so Plasma does not
    # draw a symlink arrow on the icon. It is rewritten at each activation.
    #
    # Placement is done through the Folder View config in plasma-org.kde.plasma.desktop-appletsrc,
    # [Containments][<id>][General]:
    #   sortMode  -1 = unsorted, which turns off auto-arranging so stored positions are used.
    #   positions JSON object keyed by logical screen resolution, e.g. "1600x900".
    #             Each value is a flat string list: number of stripes, icons per stripe,
    #             then per icon its file URL, its stripe (column) and position in the stripe (row).
    #             "1","1",<url>,"0","0" puts the icon in the first slot, which is the top-left.
    #
    # The containment id differs per machine, so this goes through the plasmashell scripting
    # D-Bus API (kde.runPlasmaScript), like wallpaper.nix. It needs a running Plasma session
    # and is skipped otherwise. Run "sudo nixos-rebuild switch" again from the desktop.
    #
    # Only the entry for the current resolution is replaced, other resolutions are kept.
    # Other icons on the Desktop are placed by Plasma in the free slots.
    home.activation.trashDesktopIcon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p "${desktopDir}"
        run install -m 644 ${trashLink} "${linkFile}"

        ${kde.runPlasmaScript ''
            var all = desktops();
            for (var i = 0; i < all.length; i++) {
                var d = all[i];
                if (d.type !== "org.kde.plasma.folder" || d.screen < 0) {
                    continue;
                }

                var g = screenGeometry(d.screen);
                var res = Math.round(g.width) + "x" + Math.round(g.height);

                d.currentConfigGroup = ["General"];

                var data = {};
                try {
                    data = JSON.parse(d.readConfig("positions", "{}"));
                } catch (e) {
                    data = {};
                }
                data[res] = ["1", "1", "file://${linkFile}", "0", "0"];

                d.writeConfig("sortMode", -1);
                d.writeConfig("positions", JSON.stringify(data));
            }
        ''}
    '';
}
