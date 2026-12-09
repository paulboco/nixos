{ ... }:

# Makes GTK apps (Meld and others) open KDE's file dialog through xdg-desktop-portal-kde
# instead of GTK's own chooser, so every app shows the same picker with the same Places panel.
# xdg-desktop-portal-kde comes with services.desktopManager.plasma6.enable in configuration.nix.
# Takes effect after the next login.
# Import from configuration.nix: imports = [ ./modules/gtk-portal.nix ];
# Does not conflict with qt-portal.nix, which only affects Qt apps.

{
    environment.sessionVariables = {
        GTK_USE_PORTAL = "1";
    };
}
