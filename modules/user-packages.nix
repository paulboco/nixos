{ config, pkgs, ... }:

{
    users.users."paulboco".packages = with pkgs; [
        # --- System ---
        tree
        rar
        unrar
        p7zip
        kdePackages.plasma-vault

        # --- IT ---
        git
        gh
        nil
        meld

        # --- Browsers ---
        # Firefox is installed by programs.firefox.enable in configuration.nix.
        # The private browser-mojo extension is cloned to ~/.extensions/browser-mojo by
        # the first-login dialog and loaded by hand: chrome://extensions, Developer
        # mode, Load unpacked.
        chromium

        # --- Media ---
        ffmpeg
        yt-dlp
        mpc-qt

        # --- Graphics ---
        gimp
        inkscape

        # --- Office ---
        # The Qt build uses KDE's own file dialogs and look.
        # Use plain `libreoffice` for the GTK build.
        libreoffice-qt

        # --- Backup ---
        # Kup adds a Backups page to System Settings and a tray applet.
        # It needs rsync (synchronized folders) or
        # bup (versioned backups) to do the work.
        kdePackages.kup
        rsync
        bup

        # Spelling dictionary for the KRunner spell command and KDE apps
        hunspellDicts.en_US
    ];
}
