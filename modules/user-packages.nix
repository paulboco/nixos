{ config, pkgs, ... }:

{
    users.users."paulboco".packages = with pkgs; [
        # --- System ---
        tree
        rar
        unrar
        p7zip

        # --- IT ---
        git
        gh
        nil
        meld

        # --- Browsers ---
        # Firefox is installed by programs.firefox.enable in configuration.nix.
        # Chromium loads the private browser-mojo extension from its clone at every start
        # (the folder is cloned by the first-login dialog). The flag works in Chromium but
        # not in Google Chrome branded builds, which removed it in Chrome 137.
        (chromium.override {
            commandLineArgs = "--load-extension=${config.users.users."paulboco".home}/.extensions/browser-mojo";
        })

        # --- Media ---
        ffmpeg
        yt-dlp
        mpc-qt

        # --- Graphics ---
        gimp
        inkscape

        # --- Office ---
        # The Qt build uses KDE's own file dialogs and look. Use plain `libreoffice` for the GTK build.
        libreoffice-qt
    ];
}
