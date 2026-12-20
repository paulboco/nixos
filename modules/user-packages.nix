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
        # Chromium loads the private browser-mojo extension from its clone at every start,
        # once the first-login dialog has cloned it. See chromium-mojo.nix.
        (import ./chromium-mojo.nix {
            inherit pkgs;
            home = config.users.users."paulboco".home;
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
