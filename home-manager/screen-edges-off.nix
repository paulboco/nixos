{ lib, pkgs, kde, ... }:

{
    # Turns Screen Edges off: no corner or edge triggers an action, switches desktops or maximizes a window.
    # The one exception is tiling, so dragging a window to the left or right edge still tiles it.
    # Writes only the keys below, other settings in kwinrc and System Settings keep working.
    # Display & Monitor > Screen Edges.
    # The keys are reapplied on every activation, so changes made on that page are reset
    # at the next reboot, or at the next rebuild that changes the Home Manager config.
    home.activation.kwinScreenEdgesOff = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kwinrc" {
            # The eight edge and corner actions. "None" is KWin's own name for no action.
            ElectricBorders = {
                Top = "None";
                TopRight = "None";
                Right = "None";
                BottomRight = "None";
                Bottom = "None";
                BottomLeft = "None";
                Left = "None";
                TopLeft = "None";
            };

            Windows = {
                # Switch desktop on edge: Disabled (0 off, 1 only while moving a window, 2 always)
                ElectricBorders = 0;

                # Maximize windows by dragging them to the top edge: off
                ElectricBorderMaximize = false;

                # Tile windows by dragging them to the left or right edge: on
                ElectricBorderTiling = true;
            };

            # Edges that effects and the window switcher claim for themselves.
            # An empty list means no edge, which is different from deleting the key
            # (that would bring back the default).
            Effect-overview = {
                BorderActivate = "";
            };

            Effect-windowview = {
                BorderActivate = "";
                BorderActivateAll = "";
                BorderActivateClass = "";
            };

            TabBox = {
                BorderActivate = "";
            };

            TabBoxAlternative = {
                BorderActivate = "";
            };
        }}

        # Make the running KWin pick up the change without a logout
        ${kde.dbusEnv}
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.KWin /KWin reconfigure || true
    '';
}
