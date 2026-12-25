{ lib, kde, ... }:

{
    # Legacy Applications (X11): "Scaled by the system".
    # Display & Monitor > Display Configuration > Legacy Applications (X11).
    # Onboard runs under XWayland (modules/onboard.nix). With the default "Apply scaling
    # themselves", XWayland hands it physical pixels at the 260% display scale, and its move
    # handle then jumps. With this on, XWayland uses logical pixels and the handle moves correctly.
    # Side effect: X11 apps are upscaled and look soft. Onboard is the only one in use.
    # The key is in kdeglobals, group KScreen. It is not read from kwinrc.
    # It is read when XWayland starts, so a change needs a logout.
    # The key is reapplied on every activation, so a change on that settings page is reset
    # at the next reboot, or at the next rebuild that changes the Home Manager config.
    # To go back to sharp X11 apps with the jumpy move handle, set it to true.
    home.activation.xwaylandClientsScale = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kdeglobals" {
            KScreen = {
                XwaylandClientsScale = false;
            };
        }}
    '';
}
