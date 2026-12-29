# Lexmark MB2200 Series on USB.
#
# The driver is read from a copy in the private nixos-settings repo, not downloaded from
# Lexmark. That repo is not cloned yet at the first rebuild of a fresh install, so the printer
# is then left out. The setup wizard (step 9) rebuilds once the file is there.
{ config, lib, pkgs, ... }:

let
    file = "Lexmark-AEX-PPD-Files-1.0-01242019.amd64.deb";
    path = "${config.users.users.paulboco.home}/nixos-settings/lexmark/${file}";
    present = builtins.pathExists path;

    # Lexmark's CUPS driver for the B2200 and MB2200 series (unfree), built from the saved file.
    driver = pkgs.lexmark-aex.overrideAttrs {
        src = builtins.path {
            inherit path;
            name = file;
            recursive = false;
            sha256 = "sha256-igrJEeFLArGbncOwk/WttnWfPjOokD0/IzpJ4VSOtHk=";
        };
    };
in
lib.mkMerge [
    {
        warnings = lib.optional (!present) "Printer left out: ${path} is missing.";
    }
    (lib.mkIf present {
        services.printing.drivers = [ driver ];

        # Tells the setup wizard that the printer is installed.
        environment.etc."paulboco/lexmark-printer".text = "";

        hardware.printers = {
            ensurePrinters = [
                {
                    name = "Lexmark_MB2200";
                    description = "Lexmark MB2200 Series";
                    # From `sudo lpinfo -v`, without the serial number, so any MB2200 on USB matches.
                    deviceUri = "usb://Lexmark/MB2200%20Series";
                    model = "Lexmark/Lexmark_MB2200_Series.ppd";
                    ppdOptions = {
                        PageSize = "Letter";
                    };
                }
            ];
            ensureDefaultPrinter = "Lexmark_MB2200";
        };
    })
]
