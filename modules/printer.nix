# Lexmark MB2200 Series on USB, declared so a fresh install sets it up by itself.
{ pkgs, ... }:

{
    # Lexmark's CUPS driver for the B2200 and MB2200 series (unfree).
    services.printing.drivers = [ pkgs.lexmark-aex ];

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
}
