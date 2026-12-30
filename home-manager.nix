{ ... }:

{
    # Fetched at build time, so no nix-channel step is needed.
    # The release must match nixpkgs (26.11). To pin an exact version, replace
    # "release-26.11" in the URL with a commit hash from the home-manager repository.
    imports = [
        "${builtins.fetchTarball "https://github.com/nix-community/home-manager/archive/release-26.11.tar.gz"}/nixos"
    ];

    home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;

        # Move any pre-existing unmanaged file aside instead of failing
        backupFileExtension = "backup";

        # paulboco imports
        users.paulboco = { lib, pkgs, ... }: {
            # Shared kwriteconfig6 / Plasma scripting helpers, passed to every module below as `kde`.
            _module.args.kde = import ./home-manager/kde-helpers.nix { inherit lib pkgs; };

            imports = [
                ./home-manager/activities.nix
                ./home-manager/activity-sidebar-right.nix
                ./home-manager/app-quadrants.nix
                ./home-manager/audio-default-sink.nix
                ./home-manager/breeze-decoration.nix
                ./home-manager/claude-web-app.nix
                ./home-manager/color-scheme.nix
                ./home-manager/desktop-icons.nix
                ./home-manager/dim-inactive.nix
                ./home-manager/dolphin.nix
                ./home-manager/dolphin-places.nix
                ./home-manager/gimp-no-dim.nix
                ./home-manager/kate.nix
                ./home-manager/kde-file-dialog.nix
                ./home-manager/konsole.nix
                ./home-manager/krunner.nix
                ./home-manager/kup.nix
                ./home-manager/meld.nix
                ./home-manager/mimeapps.nix
                ./home-manager/mouse.nix
                ./home-manager/night-light.nix
                ./home-manager/release-notify.nix
                ./home-manager/onboard-launcher.nix
                ./home-manager/onboard-rule.nix
                ./home-manager/onboard-settings.nix
                ./home-manager/plasma-clock.nix
                ./home-manager/plasma-minimize-all.nix
                ./home-manager/plasma-panel.nix
                ./home-manager/plasma-panel-widgets.nix
                ./home-manager/plasma-pinned-apps.nix
                ./home-manager/plasma-scale.nix
                ./home-manager/plasma-systray.nix
                ./home-manager/plasma-vault.nix
                ./home-manager/power.nix
                ./home-manager/screen-edges-off.nix
                ./home-manager/screen-lock.nix
                ./home-manager/session.nix
                ./home-manager/splash.nix
                ./home-manager/sublime-merge.nix
                ./home-manager/paulboco-setup-wizard.nix
                ./home-manager/theme.nix
                ./home-manager/toolbar-style.nix
                ./home-manager/toolbox-widget.nix
                ./home-manager/trash.nix
                ./home-manager/volume-scroll-widget.nix
                ./home-manager/volume-scroll-area.nix
                ./home-manager/wallpaper.nix
                ./home-manager/xwayland-scaling.nix
            ];
        };

        # Set once; never change after first activation
        sharedModules = [
            { home.stateVersion = "26.11"; }
        ];
    };
}
