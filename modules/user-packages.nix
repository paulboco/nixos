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
        chromium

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
