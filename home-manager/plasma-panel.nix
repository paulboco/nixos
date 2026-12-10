# Panel settings for every Plasma panel:
#
#   opacity   translucent
#   floating  disabled
#   height    from screen.nix
#
# Each value is written only when it differs, so a login with nothing to do changes nothing.
# Import from home-manager.nix: ./home-manager/plasma-panel.nix
{ pkgs, lib, ... }:

let
    # Panel settings. Change these values, except height, which is set in screen.nix.
    opacity = "translucent";  # adaptive, opaque or translucent
    floating = false;
    height = (import ./screen.nix).panelHeight;  # set in screen.nix

    panelScript = pkgs.writeText "panel-settings.js" ''
        var wantedOpacity = "${opacity}";
        var wantedFloating = ${if floating then "true" else "false"};
        var wantedHeight = ${toString height};

        var done = false;
        var ps = panels();
        for (var i = 0; i < ps.length; i++) {
            var p = ps[i];

            if (p.opacity !== wantedOpacity) {
                p.opacity = wantedOpacity;
            }
            if (p.floating !== wantedFloating) {
                p.floating = wantedFloating;
            }
            if (p.height !== wantedHeight) {
                p.height = wantedHeight;
            }

            done = true;
        }
        if (done) {
            print("PANEL_DONE");
        }
    '';

    setPanel = pkgs.writeShellApplication {
        name = "plasma-panel";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep ];
        text = ''
            script=$(cat ${panelScript})
            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$script" 2>/dev/null || true)
                if printf '%s' "$out" | grep -q PANEL_DONE; then
                    exit 0
                fi
                sleep 2
            done
            echo "No Plasma panel found after 60 seconds" >&2
            exit 1
        '';
    };
in
{
    # One-shot user service, run at each Plasma login
    systemd.user.services.plasma-panel = {
        Unit = {
            Description = "Set panel opacity, floating and height";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe setPanel;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
