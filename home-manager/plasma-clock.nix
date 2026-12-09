# Format the panel clock (Digital Clock widget) as two lines:
#
#     10:00 PM
#     Wed Dec 8
#
# 12-hour time with AM/PM, and the date below the time as weekday, month, day, no year.
# Qt date formats have no ordinal support, so there is no "th" suffix.
#
# The clock stores its settings in the [Appearance] group of its applet config:
#   use24hFormat      0 = 12 hour, 1 = region default, 2 = 24 hour
#   showDate          show the date at all
#   dateDisplayFormat BesideTime or BelowTime
#   dateFormat        shortDate, longDate, isoDate or custom
#   customDateFormat  Qt date format, used when dateFormat is custom
#
# It writes a key only when its value differs, so a login with nothing to do writes nothing.
# Import from home-manager.nix: ./home-manager/plasma-clock.nix
{ pkgs, lib, ... }:

let
    clockScript = pkgs.writeText "clock-format.js" ''
        var wanted = {
            "use24hFormat": "0",
            "showDate": "true",
            "dateDisplayFormat": "BelowTime",
            "dateFormat": "custom",
            "customDateFormat": "ddd MMM d"
        };

        var done = false;
        var ps = panels();
        for (var i = 0; i < ps.length; i++) {
            var ids = ps[i].widgetIds;
            for (var j = 0; j < ids.length; j++) {
                var w = ps[i].widgetById(ids[j]);
                if (w.type !== "org.kde.plasma.digitalclock") {
                    continue;
                }
                w.currentConfigGroup = ["Appearance"];

                for (var key in wanted) {
                    if (String(w.readConfig(key)) !== wanted[key]) {
                        w.writeConfig(key, wanted[key]);
                    }
                }

                done = true;
            }
        }
        if (done) {
            print("CLOCK_DONE");
        }
    '';

    setClock = pkgs.writeShellApplication {
        name = "plasma-clock";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep ];
        text = ''
            script=$(cat ${clockScript})
            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$script" 2>/dev/null || true)
                if printf '%s' "$out" | grep -q CLOCK_DONE; then
                    exit 0
                fi
                sleep 2
            done
            echo "Digital clock not found after 60 seconds" >&2
            exit 1
        '';
    };
in
{
    systemd.user.services.plasma-clock = {
        Unit = {
            Description = "Format the panel clock as 'h:mm AP' with 'ddd MMM d' below";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe setClock;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
