{ ... }:

# Makes the Plasma volume widget (tray icon) follow "Invert scroll direction".
# Upstream deliberately undoes natural scrolling there (plasma-pa applet/main.qml,
# `wheel.inverted ? -1 : 1`), and KDE closed the bug reports as intentional.
# This drops that factor, so natural scrolling reverses the volume direction too.
#
# Only the tray icon is changed. The sliders inside the popup are in VolumeSlider.qml
# and are left alone.
#
# replace-fail breaks the build if a Plasma update changes that line, so the patch
# never silently stops working. Remove this module if KDE adds a setting for it.
# Import from configuration.nix: imports = [ ./modules/volume-scroll.nix ];

{
    nixpkgs.overlays = [
        (final: prev: {
            kdePackages = prev.kdePackages.overrideScope (kfinal: kprev: {
                plasma-pa = kprev.plasma-pa.overrideAttrs (old: {
                    postPatch = (old.postPatch or "") + ''
                        substituteInPlace applet/main.qml \
                            --replace-fail "(wheel.inverted ? -1 : 1) * " ""
                    '';
                });
            });
        })
    ];
}
