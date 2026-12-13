# Use "Minimize All Windows" in the panel instead of "Peek at Desktop".
#
# These are two separate widgets. "Show Alternatives" in the widget's right click menu just
# swaps one for the other:
#   org.kde.plasma.showdesktop   Peek at Desktop
#   org.kde.plasma.minimizeall   Minimize All Windows
#
# At every Plasma login, any Peek at Desktop widget on a panel is removed and a Minimize All
# Windows widget is added at the same position. It changes nothing when the panel already
# has Minimize All Windows, so it is safe to run every login.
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
            for (var j = 0; j < ids.length; j++) {
                var w = panel.widgetById(ids[j]);
                if (replaceTypes.indexOf(w.type) === -1) {
                    continue;
                }

                // Remember where the old widget sits, so the new one takes its place.
                var position = w.index;
                w.remove();
                var replacement = panel.addWidget(wantedType);
                replacement.index = position;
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
