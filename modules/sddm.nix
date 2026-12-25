{ pkgs, ... }:

let
    # Desktop scale in percent, so the login screen always matches the desktop.
    scale = (import ../home-manager/screen.nix).scale;
    scaleFactor = builtins.toJSON (scale / 100.0);       # 260 -> "2.6"
    fontDpi = toString ((96 * scale + 50) / 100);        # 96 x the scale, rounded: 260 -> "250"
in
{
    services.displayManager.sddm.enable = true;

    # Run the login screen under X11, because qtvirtualkeyboard does not work in a Wayland greeter.
    # The desktop session you log into stays Plasma (Wayland).
    services.displayManager.sddm.wayland.enable = false;

    # Adds the on-screen keyboard button to the SDDM login screen
    services.displayManager.sddm.extraPackages = [ pkgs.kdePackages.qtvirtualkeyboard ];
    services.displayManager.sddm.settings.General.InputMethod = "qtvirtualkeyboard";

    # Scale the login screen like the desktop. To change it, edit home-manager/screen.nix.
    # QML_DISABLE_DISK_CACHE stops Qt from reusing stale compiled QML: Nix store files all have
    # the same timestamp, so an edited theme file at the same path would keep showing its old version.
    services.displayManager.sddm.settings.General.GreeterEnvironment = "QT_SCREEN_SCALE_FACTORS=${scaleFactor},QT_FONT_DPI=${fontDpi},QML_DISABLE_DISK_CACHE=1";

    # Num Lock on at the login screen (documented for the X11 greeter)
    services.displayManager.sddm.settings.General.Numlock = "on";

    # Keep the monitor on at the login screen. The greeter runs under X11, which blanks the
    # screen and powers off the monitor (DPMS) after about 10 minutes by default.
    services.xserver.displayManager.setupCommands = ''
        ${pkgs.xset}/bin/xset s off
        ${pkgs.xset}/bin/xset s noblank
        ${pkgs.xset}/bin/xset -dpms
    '';
}
