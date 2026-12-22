{ config, pkgs, ... }:

# Turns the WiFi radio off at every boot. You can turn it on again from the
# network tray icon or with "nmcli radio wifi on", and it stays on until reboot.
#
# This goes through NetworkManager rather than "rfkill block", so that
# NetworkManager's own saved radio state agrees that WiFi is off.
#
# Import from configuration.nix: ./modules/wifi-off.nix

{
    systemd.services.wifi-off = {
        description = "Turn the WiFi radio off at boot";
        wantedBy = [ "multi-user.target" ];
        wants = [ "NetworkManager.service" ];
        after = [ "NetworkManager.service" ];

        # A rebuild must not turn off WiFi that was switched on by hand
        restartIfChanged = false;

        serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${config.networking.networkmanager.package}/bin/nmcli radio wifi off";
        };
    };
}
