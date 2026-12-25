# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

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
            ./modules/no-sleep.nix
            ./modules/swap-pgup-end.nix
            ./modules/qt-portal.nix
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

    networking.hostName = "nixos"; # Define your hostname.
    # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

    # Configure network proxy if necessary
    # networking.proxy.default = "http://user:password@proxy:port/";
    # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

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
        # If you want to use JACK applications, uncomment this
        # jack.enable = true;
    };

    # Enable touchpad support (enabled default in most desktopManager).
    # services.libinput.enable = true;

    # Define a user account. Don't forget to set a password with ‘passwd’.
    users.users."paulboco" = {
        isNormalUser = true;
        description = "paulboco";
        extraGroups = [ "networkmanager" "wheel" ];
        packages = with pkgs; [
            kdePackages.kate
        #  thunderbird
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

    # List packages installed in system profile.
    # You can use https://search.nixos.org/ to find more packages (and options).
    environment.systemPackages = with pkgs; [
        gparted
    ];

    # Some programs need SUID wrappers, can be configured further or are
    # started in user sessions.
    # programs.mtr.enable = true;
    # programs.gnupg.agent = {
    #   enable = true;
    #   enableSSHSupport = true;
    # };

    # List services that you want to enable:

    # Enable the OpenSSH daemon.
    # services.openssh.enable = true;

    # Open ports in the firewall.
    # networking.firewall.allowedTCPPorts = [ ... ];
    # networking.firewall.allowedUDPPorts = [ ... ];
    # Or disable the firewall altogether.
    # networking.firewall.enable = false;

    # Copy the NixOS configuration file and link it from the resulting system
    # (/run/current-system/configuration.nix). This is useful in case you
    # accidentally delete configuration.nix.
    # system.copySystemConfiguration = true;

    # This option defines the first version of NixOS you have installed on this particular machine,
    # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
    #
    # Most users should NEVER change this value after the initial install, for any reason,
    # even if you've upgraded your system to a new NixOS release.
    #
    # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
    # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
    # to actually do that.
    #
    # This value being lower than the current NixOS release does NOT mean your system is
    # out of date, out of support, or vulnerable.
    #
    # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
    # and migrated your data accordingly.
    #
    # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
    system.stateVersion = "26.11"; # Did you read the comment?

}
