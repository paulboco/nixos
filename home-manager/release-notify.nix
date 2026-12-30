{ pkgs, ... }:

# Tells you when a new NixOS release is out and offers to upgrade to it.
# Checks daily, notifies every other day, and daily once the current release is out of support.
# Try it without changing anything: nixos-release-notify test

let
    notify = pkgs.writeShellApplication {
        name = "nixos-release-notify";
        runtimeInputs = with pkgs; [
            coreutils
            curl
            diffutils
            git
            gnused
            gnugrep
            libnotify
            systemd
            kdePackages.konsole
        ];
        text = builtins.readFile ./release-notify.sh;
    };
in
{
    home.packages = [ notify ];

    systemd.user.services.nixos-release-notify = {
        Unit.Description = "Check for a new NixOS release";
        Service = {
            Type = "oneshot";
            ExecStart = "${notify}/bin/nixos-release-notify check";
            # A notification waits for an answer. Give up after 12 hours so the next check can run.
            TimeoutStartSec = "13h";
        };
    };

    systemd.user.timers.nixos-release-notify = {
        Unit.Description = "Daily check for a new NixOS release";
        Timer = {
            OnStartupSec = "5min";
            OnCalendar = "daily";
            Persistent = true;
        };
        Install.WantedBy = [ "timers.target" ];
    };
}
