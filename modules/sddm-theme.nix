{ pkgs, ... }:

# Custom SDDM login screen: a copy of the Breeze theme (Plasma 6.8.3) with
#   - a black background with animated Matrix rain over it (MatrixRain.qml)
#   - lime green text
#   - no user list or avatar, and no "Other..." button (a username box is shown, pre-filled)
#   - only Restart, Shut Down and the Virtual Keyboard button
#   - the Desktop Session button hidden (Plasma Wayland is the last-used session)
#   - lime text on dark gray in the username and password boxes (Login.qml)
# The clock and date come from Breeze's own Clock component.
#
# modules/sddm-theme/MatrixRain.qml is new, plain QtQuick, settings at the top.
# modules/sddm-theme/Main.qml and Login.qml are patched copies of Breeze's files. After a Plasma
# update, diff it against the new Breeze Main.qml if the login screen looks wrong.
# The copies need Plasma 6.8 or newer. On older Plasma the greeter logs
# `Cannot assign to non-existent property "passwordField"` and falls back to SDDM's own theme
# (blue background, white input boxes).
# Import from configuration.nix: imports = [ ./modules/sddm-theme.nix ];

let
    breeze = "${pkgs.kdePackages.plasma-desktop}/share/sddm/themes/breeze";

    sddmThemeLime = pkgs.runCommand "sddm-theme-lime" { } ''
        dir=$out/share/sddm/themes/lime
        mkdir -p "$dir"
        cp -rL ${breeze}/. "$dir/"
        chmod -R u+w "$dir"
        cp ${./sddm-theme/Main.qml} "$dir/Main.qml"
        cp ${./sddm-theme/Login.qml} "$dir/Login.qml"
        cp ${./sddm-theme/MatrixRain.qml} "$dir/MatrixRain.qml"
        cp ${./sddm-theme/theme.conf} "$dir/theme.conf"
        sed -i 's/^Theme-Id=.*/Theme-Id=lime/' "$dir/metadata.desktop"
    '';
in

{
    environment.systemPackages = [ sddmThemeLime ];
    services.displayManager.sddm.theme = "lime";
}
