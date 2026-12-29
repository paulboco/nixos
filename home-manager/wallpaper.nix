{ lib, pkgs, kde, activities, ... }:

let
    # One picture per activity, kept in ./wallpapers. They are only copied to
    # ~/.local/share/wallpapers/paulboco, where Plasma's wallpaper settings list them.
    # Set them with "Install wallpapers" on step 8 of the PaulboCo Setup wizard. Loading them
    # at the first login after a fresh install seemed to leave the panel and Trash
    # icon missing (2026-12-26).
    wallpaperDir = ".local/share/wallpapers/paulboco";

    # Until a picture is set, each activity has a plain color. A desktop that already
    # shows one of the copied pictures is left alone, so a rebuild keeps the choice.
    # The activation script below defines `codeId` in front of this.
    wallpaperScript = ''
        function paint(list, color) {
            for (var i = 0; i < list.length; i++) {
                var d = list[i];
                d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
                var image = String(d.readConfig("Image", ""));
                if (d.wallpaperPlugin == "org.kde.image" && image.indexOf("/${wallpaperDir}/") >= 0) {
                    continue;
                }
                d.wallpaperPlugin = "org.kde.color";
                d.currentConfigGroup = ["Wallpaper", "org.kde.color", "General"];
                d.writeConfig("Color", color);
            }
        }

        paint(desktops(), "#001600");
        if (codeId) {
            paint(desktopsForActivity(codeId), "#201000");
        }
    '';
in

{
    # Real copies, not home.file links: Plasma follows a link when the picture is
    # chosen and would save the Nix store path, which changes with the picture.
    home.activation.wallpaperFiles = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${pkgs.coreutils}/bin/install -Dm644 ${./wallpapers/daily-wallpaper.png} \
            "$HOME/${wallpaperDir}/daily-wallpaper.png"
        run ${pkgs.coreutils}/bin/install -Dm644 ${./wallpapers/coding-wallpaper.png} \
            "$HOME/${wallpaperDir}/coding-wallpaper.png"
    '';

    # The wallpaper lives in plasma-org.kde.plasma.desktop-appletsrc under
    # [Containments][<id>][Wallpaper]..., and the containment id differs per machine.
    # So instead of kwriteconfig6 this asks the running plasmashell to set it through its
    # scripting D-Bus API (kde.runPlasmaScript), which writes the right containment on every desktop.
    #
    # Plain Color is the org.kde.color plugin, with the color in [Wallpaper][org.kde.color][General].
    # Write the color as "#rrggbb". writeConfig also hands the text straight to the live wallpaper,
    # which cannot read KConfig's "R,G,B" form and turns black until plasmashell restarts.
    #
    # This needs a running Plasma session. If plasmashell is not up (first boot, SSH rebuild),
    # the step is skipped and does nothing. Then run
    # "sudo systemctl restart home-manager-paulboco.service" from the desktop.
    home.activation.wallpaperSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # Wallpaper > Wallpaper type: Plain Color
        ${kde.dbusEnv}
        code=$(${activities.id} --create Code 2>/dev/null) || code=""
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell \
            org.kde.PlasmaShell.evaluateScript \
            "var codeId = \"$code\";"${lib.escapeShellArg wallpaperScript} || true
    '';
}
