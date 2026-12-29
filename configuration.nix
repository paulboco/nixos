{ config, lib, pkgs, ... }:

{
    imports =
        [   # hardware scan results
            ./hardware-configuration.nix

            # --- modules ---
            ./modules/user-packages.nix
            ./modules/numlock.nix
            ./modules/sddm.nix
            ./modules/sddm-theme.nix
            ./modules/boot.nix
            ./modules/nix-gc.nix
            ./modules/no-sleep.nix
            ./modules/swap-pgup-end.nix
            ./modules/gtk-portal.nix
            ./modules/pipewire-no-x11-bell.nix
            ./modules/onboard.nix
            ./modules/hide-drives.nix
            ./modules/backup-drive.nix
            ./modules/udisks-no-password.nix
            ./modules/browsers.nix
            ./modules/sublime.nix
            ./modules/shared-drive.nix
            ./modules/wifi-off.nix
            ./modules/printer.nix
            ./modules/scanner.nix

            # --- home-manager ---
            ./home-manager.nix
        ];

    # This config is written for NixOS 26.11 (Plasma 6.8 login theme, Home Manager release-26.11).
    # Stop the build with a clear message when the system is older, instead of building a broken setup.
    assertions = [
        {
            assertion = lib.versionAtLeast config.system.nixos.release "26.11";
            message = "This configuration needs NixOS 26.11 or newer, but the system is on ${config.system.nixos.release}. Switch the channel to nixos-26.11 and rebuild.";
        }
    ];

    # Use the systemd-boot EFI boot loader.
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;

    networking.hostName = "nixos";

    # Enable networking
    networking.networkmanager.enable = true;

    # Set your time zone.
    time.timeZone = "America/Chicago";

    # Select internationalisation properties.
    i18n.defaultLocale = "en_US.UTF-8";

    i18n.extraLocaleSettings = {
        LC_ADDRESS = "en_US.UTF-8";
        LC_IDENTIFICATION = "en_US.UTF-8";
        LC_MEASUREMENT = "en_US.UTF-8";
        LC_MONETARY = "en_US.UTF-8";
        LC_NAME = "en_US.UTF-8";
        LC_NUMERIC = "en_US.UTF-8";
        LC_PAPER = "en_US.UTF-8";
        LC_TELEPHONE = "en_US.UTF-8";
        LC_TIME = "en_US.UTF-8";
    };

    # Enable the X11 windowing system. Keep it on: the desktop session is Wayland, but the
    # SDDM login screen runs under X11 (modules/sddm.nix).
    services.xserver.enable = true;

    # Enable the KDE Plasma Desktop Environment.
    services.desktopManager.plasma6.enable = true;

    # Plasma 6 enables the KDE PIM suite (Kontact, Merkuro, Akonadi) by default. Not wanted.
    programs.kde-pim.enable = false;

    # Discover (the Plasma software center) is not wanted. Packages come from this config and
    # nixos-rebuild, not from Discover. It would only help with Flatpak apps (services.flatpak
    # is not enabled) and firmware updates (services.fwupd is not enabled).
    # "Get New..." buttons in System Settings do not need it. Remove this line if Flatpak is enabled.
    environment.plasma6.excludePackages = [ pkgs.kdePackages.discover ];

    # Configure keymap in X11
    services.xserver.xkb = {
        layout = "us";
        variant = "";
    };

    # Enable CUPS to print documents.
    services.printing.enable = true;

    # Enable sound with pipewire.
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
    };

    # Define a user account.
    users.users."paulboco" = {
        isNormalUser = true;
        description = "paulboco";
        extraGroups = [ "networkmanager" "wheel" ];
        packages = with pkgs; [
            kdePackages.kate
        ];
    };

    # Install firefox
    programs.firefox.enable = true;

    # Needed by meld's dconf settings in home-manager/meld.nix
    programs.dconf.enable = true;

    # GParted needs the setuid pkexec wrapper (opt-in since NixOS 26.11)
    security.polkit.enablePkexecWrapper = true;

    # Allow unfree packages
    nixpkgs.config.allowUnfree = true;

    # System-wide packages. Most user packages are in modules/user-packages.nix.
    environment.systemPackages = with pkgs; [
        gparted
    ];

    # The NixOS release first installed on this machine. It keeps stored data compatible and
    # does not upgrade anything. Do not change it, even after moving to a newer release.
    # See `man configuration.nix`.
    system.stateVersion = "26.11";
}
