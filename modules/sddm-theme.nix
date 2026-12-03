{ pkgs, ... }:

# Custom SDDM login screen: a copy of the Breeze theme (Plasma 6.6.6) with
#   - a solid black background
#   - lime green text
#   - no user list or avatar, and no "Other..." button (a username box is shown, pre-filled)
#   - only Restart, Shut Down and the Virtual Keyboard button
#   - the Desktop Session button hidden (Plasma Wayland is the last-used session)
# The clock and date come from Breeze's own Clock component.
#
# modules/sddm-theme/Main.qml is a patched copy of Breeze's Main.qml. After a Plasma
# update, diff it against the new Breeze Main.qml if the login screen looks wrong.
# Import from configuration.nix: imports = [ ./modules/sddm-theme.nix ];

let
    breeze = "${pkgs.kdePackages.plasma-desktop}/share/sddm/themes/breeze";

    sddmThemeLime = pkgs.runCommand "sddm-theme-lime" { } ''
        dir=$out/share/sddm/themes/lime
        mkdir -p "$dir"
        cp -rL ${breeze}/. "$dir/"
        chmod -R u+w "$dir"
        cp ${./sddm-theme/Main.qml} "$dir/Main.qml"
        cp ${./sddm-theme/theme.conf} "$dir/theme.conf"
        sed -i 's/^Theme-Id=.*/Theme-Id=lime/' "$dir/metadata.desktop"
    '';
in

{
    environment.systemPackages = [ sddmThemeLime ];
    services.displayManager.sddm.theme = "lime";
}
