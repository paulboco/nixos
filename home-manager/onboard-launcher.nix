{ ... }:

{
    # Replaces the menu entry that the onboard package installs. Same desktop ID (onboard.desktop),
    # and a file in ~/.local/share/applications takes precedence over the system one.
    # The package's own entry runs Onboard as a native Wayland app, which cannot send keys.
    # This one runs onboard-x11 (modules/virtual-keyboard.nix), which forces XWayland.
    xdg.desktopEntries.onboard = {
        name = "Onboard";
        genericName = "Virtual Keyboard";
        comment = "On-screen keyboard with Ctrl, Alt and function keys";
        exec = "onboard-x11";
        icon = "onboard";
        terminal = false;
        categories = [ "Utility" ];
    };
}
