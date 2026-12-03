{ pkgs, ... }:

{
    # Run the login screen under X11, because qtvirtualkeyboard does not work in a Wayland greeter.
    # The desktop session you log into stays Plasma (Wayland).
    services.displayManager.sddm.wayland.enable = false;

    # Adds the on-screen keyboard button to the SDDM login screen
    services.displayManager.sddm.extraPackages = [ pkgs.kdePackages.qtvirtualkeyboard ];
    services.displayManager.sddm.settings.General.InputMethod = "qtvirtualkeyboard";

    # Scale the login screen to match the 230% desktop scale
    services.displayManager.sddm.settings.General.GreeterEnvironment = "QT_SCREEN_SCALE_FACTORS=2.3,QT_FONT_DPI=221";
}
