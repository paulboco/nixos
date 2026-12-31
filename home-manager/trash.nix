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

    emptyTrashState = pkgs.writeText "trashrc" ''
        [Status]
        Empty=true
    '';
in
{
    # Creates ~/.config/trashrc when it is missing, as after a fresh install.
    #
    # KDE records there whether the Trash is empty, but only creates the file when something
    # is first put in the Trash. Plasma sets up its watch on the file at login, and skips it
    # if the file does not exist, so the desktop icon stays "empty" until the next login.
    # An existing file is never changed.
    home.activation.trashState = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -e "${config.xdg.configHome}/trashrc" ]; then
            run install -D -m 644 ${emptyTrashState} "${config.xdg.configHome}/trashrc"
        fi
    '';

    # Puts a Trash icon in the top-left slot of the Desktop (Folder View).
    #
    # The link is copied in as a real file, not a home.file symlink, so Plasma does not
    # draw a symlink arrow on the icon. It is removed and copied in again at each activation.
    #
    # Placement is done through the Folder View config in plasma-org.kde.plasma.desktop-appletsrc,
    # [Containments][<id>][General]:
    #   sortMode  -1 = unsorted, which turns off auto-arranging so stored positions are used.
    #   positions JSON object keyed by logical screen resolution, e.g. "1600x900".
    #             Each value is a flat string list: number of stripes, icons per stripe,
    #             then per icon its URL (desktop:/<file name>, not file://), its stripe (column)
    #             and its position in the stripe (row).
    #             "1","1",<url>,"0","0" puts the icon in the first slot, which is the top-left.
    #
    # The containment id differs per machine, so this goes through the plasmashell scripting
    # D-Bus API (kde.runPlasmaScript), like wallpaper.nix. It needs a running Plasma session
    # and is skipped otherwise. Then run
    # "sudo systemctl restart home-manager-paulboco.service" from the desktop.
    #
    # Only the current resolution is changed, other resolutions are kept. Other icons keep
    # their saved positions. An icon saved in the first slot is placed again by Plasma.
    home.activation.trashDesktopIcon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p "${desktopDir}"

        # The order matters. A running desktop keeps its own copy of the positions and saves it
        # over ours, but it reads the saved ones again when an icon appears. So take the icon
        # away, write the position, then put the icon back. The pauses let Plasma catch up.
        run rm -f "${linkFile}"
        run sleep 2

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

                // Keep the other icons where they are. Put Trash in the first slot, and drop
                // any old Trash entry and whatever else was saved in that slot.
                var old = Array.isArray(data[res]) ? data[res] : [];
                var entry = old.length >= 2 ? old.slice(0, 2) : ["1", "1"];
                entry.push("desktop:/trash.desktop", "0", "0");
                for (var j = 2; j + 2 < old.length; j += 3) {
                    var isTrash = /\/trash\.desktop$/.test(old[j]);
                    var inFirstSlot = String(old[j + 1]) === "0" && String(old[j + 2]) === "0";
                    if (!isTrash && !inFirstSlot) {
                        entry.push(old[j], old[j + 1], old[j + 2]);
                    }
                }
                data[res] = entry;

                d.writeConfig("sortMode", -1);
                d.writeConfig("positions", JSON.stringify(data));
            }
        ''}

        run sleep 1
        run install -m 644 ${trashLink} "${linkFile}"
    '';
}
