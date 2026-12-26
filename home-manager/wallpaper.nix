{ lib, pkgs, kde, activities, ... }:

let
    # One picture per activity, kept in ./wallpapers. Nix copies them into the store.
    daily = "file://${./wallpapers/daily-wallpaper.png}";
    code = "file://${./wallpapers/coding-wallpaper.png}";

    # Daily's picture on every desktop. Then Code's desktops get their own.
    # The activation script below defines `codeId` in front of this.
    wallpaperScript = ''
        function paint(list, image) {
            for (var i = 0; i < list.length; i++) {
                var d = list[i];
                d.wallpaperPlugin = "org.kde.image";
                d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
                d.writeConfig("Image", image);
                // Positioning: Scaled and Cropped
                d.writeConfig("FillMode", 2);
            }
        }

        paint(desktops(), ${builtins.toJSON daily});
        if (codeId) {
            paint(desktopsForActivity(codeId), ${builtins.toJSON code});
        }
    '';
in

{
    # The wallpaper lives in plasma-org.kde.plasma.desktop-appletsrc under
    # [Containments][<id>][Wallpaper]..., and the containment id differs per machine.
    # So instead of kwriteconfig6 this asks the running plasmashell to set it through its
    # scripting D-Bus API (kde.runPlasmaScript), which writes the right containment on every desktop.
    #
    # Image is the org.kde.image plugin, with the file URL in [Wallpaper][org.kde.image][General].
    #
    # This needs a running Plasma session. If plasmashell is not up (first boot, SSH rebuild),
    # the step is skipped and does nothing. Then run
    # "sudo systemctl restart home-manager-paulboco.service" from the desktop.
    home.activation.wallpaperSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # Wallpaper > Wallpaper type: Image
        ${kde.dbusEnv}
        code=$(${activities.id} --create Code 2>/dev/null) || code=""
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell \
            org.kde.PlasmaShell.evaluateScript \
            "var codeId = \"$code\";"${lib.escapeShellArg wallpaperScript} || true
    '';
}
