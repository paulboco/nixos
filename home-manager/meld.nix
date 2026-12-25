{ ... }:

{
    # Meld stores its preferences in GSettings (dconf), not in a config file, so this uses
    # dconf.settings instead of the kwriteconfig6 activation scripts used for the KDE apps.
    # Home Manager writes these keys at activation, other meld keys are left alone.
    # meld itself is installed in modules/user-packages.nix.
    # Needs programs.dconf.enable = true in configuration.nix.
    # Compare with the live values using: dconf dump /org/gnome/meld/
    dconf.settings = {
        "org/gnome/meld" = {
            highlight-current-line = true;
            highlight-syntax = true;
            indent-width = 4;
            insert-spaces-instead-of-tabs = true;
            prefer-dark-theme = true;
            show-line-numbers = true;
            style-scheme = "cobalt";
            wrap-mode = "none";
        };

        # Meld rewrites this on every close, so each activation (a reboot, or a rebuild that
        # changes the Home Manager config) resets the window to this size.
        "org/gnome/meld/window-state" = {
            height = 300;
            width = 600;
        };
    };
}
