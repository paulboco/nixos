{ lib, kde, pkgs, ... }:

{
    # Window Decorations > Breeze > Configure. Writes only the keys below to ~/.config/breezerc,
    # so other Breeze settings keep working.
    #
    # The shadow doubles as the "glow" that marks the active window. ShadowColor is the glow color,
    # given as R,G,B. It matches the brown titlebar from color-scheme.nix.
    home.activation.breezeDecoration = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "breezerc" {
            Common = {
                OutlineCloseButton = true;
                ShadowColor = "100,47,0";
                ShadowSize = "ShadowSmall";
            };
        }}

        # Ask KWin to reload the decoration. Needs a running Plasma session, skipped otherwise.
        ${kde.dbusEnv}
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.KWin /KWin reconfigure || true
    '';
}
