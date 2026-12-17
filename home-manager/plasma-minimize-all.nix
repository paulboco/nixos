# Use "Minimize All Windows" in the panel instead of "Peek at Desktop".
#
# These are two separate widgets. "Show Alternatives" in the widget's right click menu just
# swaps one for the other:
#   org.kde.plasma.showdesktop   Peek at Desktop
#   org.kde.plasma.minimizeall   Minimize All Windows
#
# At every Plasma login, any Peek at Desktop widget on a panel is removed and a Minimize All
# Windows widget is added at the right end, if the panel has none. A panel that has several
# Minimize All Windows widgets keeps the newest one and loses the others. It changes nothing
# when the panel already has exactly one, so it is safe to run every login.
# Import from home-manager.nix: ./home-manager/plasma-minimize-all.nix
{ pkgs, lib, ... }:

let
    minimizeScript = pkgs.writeText "minimize-all.js" ''
        var wantedType = "org.kde.plasma.minimizeall";
        var replaceTypes = [
            "org.kde.plasma.showdesktop",
            "org.kde.plasma.peekatdesktop"
        ];

        var done = false;
        var ps = panels();
        for (var i = 0; i < ps.length; i++) {
            var panel = ps[i];
            var ids = panel.widgetIds;

            // Sort the panel's widgets: Minimize All widgets to keep or drop, and Peek at Desktop.
            // The newest Minimize All (highest id) is kept. An older one is a leftover.
            var minimizeIds = [];
            var peekIds = [];
            for (var j = 0; j < ids.length; j++) {
                var w = panel.widgetById(ids[j]);
                if (w.type === wantedType) {
                    minimizeIds.push(Number(ids[j]));
                } else if (replaceTypes.indexOf(w.type) !== -1) {
                    peekIds.push(Number(ids[j]));
                }
            }
            var keepId = minimizeIds.length > 0 ? Math.max.apply(null, minimizeIds) : -1;

            for (var k = 0; k < minimizeIds.length; k++) {
                if (minimizeIds[k] !== keepId) {
                    panel.widgetById(minimizeIds[k]).remove();
                }
            }
            for (var m = 0; m < peekIds.length; m++) {
                panel.widgetById(peekIds[m]).remove();
            }

            // addWidget appends at the right end, which is where Peek at Desktop sits by
            // default. The widget's "index" is not used: it reads the saved order, which lags
            // the live panel, and moved the new widget to the wrong place.
            if (keepId === -1 && peekIds.length > 0) {
                panel.addWidget(wantedType);
            }
            done = true;
        }
        if (done) {
            print("MINIMIZEALL_DONE");
        }
    '';

    setMinimizeAll = pkgs.writeShellApplication {
        name = "plasma-minimize-all";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep ];
        text = ''
            script=$(cat ${minimizeScript})
            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$script" 2>/dev/null || true)
                if printf '%s' "$out" | grep -q MINIMIZEALL_DONE; then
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
    systemd.user.services.plasma-minimize-all = {
        Unit = {
            Description = "Use Minimize All Windows instead of Peek at Desktop in the panel";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe setMinimizeAll;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
