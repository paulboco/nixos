{ lib, pkgs, kde, ... }:

{
    # Writes only the keys below, other settings in kwinrc and System Settings keep working.
    # Desktop Effects > Appearance > Dim Inactive.
    home.activation.dimInactiveSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kwinrc" {
            Plugins = {
                # Turn the effect on
                diminactiveEnabled = true;
            };

            Effect-diminactive = {
                # How dark inactive windows get:
                # 0 to 100 i.e., no dim to black, lightest to darkest
                Strength = 50;
            };
        }}

        # Make the running KWin pick up the change without a logout
        ${kde.dbusEnv}
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.KWin /KWin reconfigure || true
    '';
}
