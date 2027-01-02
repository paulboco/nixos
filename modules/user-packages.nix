{ config, pkgs, ... }:

{
    users.users."paulboco".packages = with pkgs; [
        # --- System ---
        tree
        rar
        unrar
        p7zip
        # Plasma Vault with a red icon (modules/vault-open.svg) while a vault is open,
        # as a warning that the vault has turned networking off. --replace-fail stops the
        # build if upstream changes the patched line.
        (kdePackages.plasma-vault.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + ''
                substituteInPlace plasma/package/contents/ui/main.qml \
                    --replace-fail 'if (inPanel) {' \
                        'if (vaultsModelActions.hasOpenVaults && !vaultsModelActions.hasError) { return "pbcvaultopen"; } if (inPanel) {'
            '';
            postInstall = (old.postInstall or "") + ''
                install -Dm644 ${./vault-open.svg} $out/share/icons/hicolor/scalable/apps/pbcvaultopen.svg
            '';
        }))

        # --- IT ---
        git
        gh
        nil
        meld
        # Secrets: the Sublime licenses in secrets/ are encrypted with an age key
        sops
        age

        # --- Browsers ---
        # Firefox is installed by programs.firefox.enable in configuration.nix.
        # The private browser-mojo extension is cloned to ~/.extensions/browser-mojo by
        # the setup wizard and loaded by hand: chrome://extensions, Developer
        # mode, Load unpacked.
        chromium

        # --- Media ---
        ffmpeg
        yt-dlp
        mpc-qt
        kdePackages.kdenlive

        # --- Graphics ---
        gimp
        inkscape

        # --- Office ---
        # The Qt build uses KDE's own file dialogs and look.
        # Use plain `libreoffice` for the GTK build.
        libreoffice-qt
        kdePackages.kcalc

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
