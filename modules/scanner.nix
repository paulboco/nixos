# Scanning with the Lexmark MB2200 Series over USB, using Lexmark's own SANE driver (unfree).
#
# The driver is read from a copy in the private nixos-settings repo, as in printer.nix.
{ config, lib, pkgs, ... }:

let
    file = "lexmark_network-scan-linux-glibc2_07262023_x86_64.deb";
    path = "${config.users.users.paulboco.home}/nixos-settings/lexmark/${file}";
    present = builtins.pathExists path;

    lexmarkScan = pkgs.stdenv.mkDerivation {
        pname = "lexmark-network-scan";
        version = "3.16.0";

        src = builtins.path {
            inherit path;
            name = file;
            recursive = false;
            sha256 = "sha256-0vwQoJRUhmffbgjb7mwunMxnbaEY19jeL9EyyQra8pw=";
        };

        nativeBuildInputs = [ pkgs.autoPatchelfHook pkgs.dpkg ];
        buildInputs = [ pkgs.stdenv.cc.cc.lib pkgs.zlib ];
        runtimeDependencies = [ pkgs.libusb1 pkgs.libusb-compat-0_1 ];

        unpackPhase = "dpkg-deb -x $src .";

        # Only the SANE backend and its settings are installed, not Lexmark's Java tools.
        installPhase = ''
            runHook preInstall

            drv=usr/local/lexmark/unix_scan_drivers

            mkdir -p $out/lib/sane $out/lib/udev/rules.d $out/etc/sane.d/dll.d $out/share/lexscan
            install -m755 $drv/lib/sane/libsane-lexmark_nscan.so.1.0.16 $out/lib/sane/
            ln -s libsane-lexmark_nscan.so.1.0.16 $out/lib/sane/libsane-lexmark_nscan.so.1

            cp -r $drv/etc $out/share/lexscan/
            # USB only. Network discovery is turned off.
            sed 's/^DISCOVER_NET_FLAG=1/DISCOVER_NET_FLAG=0/' $drv/etc/lexmark_nscan.conf \
                > $out/etc/sane.d/lexmark_nscan.conf
            echo lexmark_nscan > $out/etc/sane.d/dll.d/lexmark_nscan

            # Lexmark's rules let every user write to the device. Limit that to the logged in user.
            sed -e 's/MODE="666"/TAG+="uaccess"/' -e 's/^ACTION!="add"/ACTION=="remove"/' \
                $drv/etc/udev/rules.d/99-lexmark.rules > $out/lib/udev/rules.d/70-lexmark-scan.rules

            runHook postInstall
        '';

        meta = {
            description = "Lexmark SANE scan driver";
            license = pkgs.lib.licenses.unfree;
            sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
            platforms = [ "x86_64-linux" ];
        };
    };
in
lib.mkMerge [
    {
        warnings = lib.optional (!present) "Scanner left out: ${path} is missing.";
    }
    (lib.mkIf present {
        # Tells the setup wizard that the scanner is installed.
        environment.etc."paulboco/lexmark-scanner".text = "";

        hardware.sane = {
            enable = true;
            extraBackends = [ lexmarkScan ];
        };

        # The driver has these paths built in.
        systemd.tmpfiles.rules = [
            "L+ /usr/lexscan - - - - ${lexmarkScan}/share/lexscan"
            "L+ /usr/lib64/libusb-1.0.so.0 - - - - ${pkgs.libusb1}/lib/libusb-1.0.so.0"
            "L+ /usr/lib64/libusb-0.1.so.4 - - - - ${pkgs.libusb-compat-0_1}/lib/libusb-0.1.so.4"
        ];
        environment.etc."sane.d/lexmark_nscan.conf".source = "${lexmarkScan}/etc/sane.d/lexmark_nscan.conf";

        # Scanning app. Skanpage crashed on this scanner when Flatbed was selected.
        environment.systemPackages = [ pkgs.simple-scan ];
    })
]
