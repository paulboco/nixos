{ pkgs, ... }:

{
    # Onboard stores its preferences in GSettings (dconf), not in a config file, so this uses
    # dconf.settings, like meld.nix. Home Manager writes these keys at activation,
    # other Onboard keys are left alone.
    # Onboard is installed in modules/onboard.nix. Its launcher is in onboard-launcher.nix.
    # Needs programs.dconf.enable = true in configuration.nix.
    # Compare with the live values using: dconf dump /org/onboard/
    #
    # The keys are reapplied on every activation, so changes made in Onboard's Preferences
    # dialog to the keys below are reset at the next reboot, or at
    # the next rebuild that changes the Home Manager config.
    dconf.settings = {
        "org/onboard" = {
            # Layout > Full Keyboard (Onboard 1.4.1 ships it as "Full Keyboard.onboard")
            layout = "${pkgs.onboard}/share/onboard/layouts/Full Keyboard.onboard";

            # Theme > Nightshade (it stays readable when XWayland upscales Onboard, see xwayland-scaling.nix)
            theme = "${pkgs.onboard}/share/onboard/themes/Nightshade.theme";

            # Status icon in the panel: off
            show-status-icon = false;
        };

        "org/onboard/window" = {
            # Window > Dock to screen edge: off (the keyboard floats as a normal window)
            docking-enabled = false;

            # Window > Transparent background: off
            # When on, the background is fully transparent and background-transparency is ignored.
            transparent-background = false;

            # Window > Background transparency: 50 (default is 10)
            background-transparency = 50.0;
        };
    };
}
