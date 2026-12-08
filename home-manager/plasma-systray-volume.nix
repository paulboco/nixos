# Keep the "Volume Scroll" tray entry on and always shown, and the built-in
# "Audio Volume" entry disabled, at every Plasma login.
#
# The tray stores its entries in the [General] group of its applet config:
#   extraItems  entries that are enabled (a disabled entry is simply not in this list)
#   shownItems  entries set to "Always shown"
#   hiddenItems entries set to "Always hidden"
# This adds local.volumescroll to extraItems and shownItems, removes it from hiddenItems,
# and removes org.kde.plasma.volume from all three lists. Other entries are kept.
#
# It changes nothing when the tray already looks like this, so it is safe to run every login.
# The widget itself is installed by volume-scroll-widget.nix.
# Import from home-manager.nix: ./home-manager/plasma-systray-volume.nix
{ pkgs, lib, ... }:

let
    trayScript = pkgs.writeText "systray-volume.js" ''
        var wanted = "local.volumescroll";
        var unwanted = "org.kde.plasma.volume";

        function readList(w, key) {
            var raw = String(w.readConfig(key) || "");
            return raw === "" ? [] : raw.split(",");
        }

        function addTo(list, item) {
            if (list.indexOf(item) === -1) {
                list.push(item);
            }
        }

        function removeFrom(list, item) {
            var idx = list.indexOf(item);
            if (idx !== -1) {
                list.splice(idx, 1);
            }
        }

        // Writes the list back only if it changed, so a login with nothing to do writes nothing.
        function update(w, key, change) {
            var list = readList(w, key);
            var before = list.join(",");
            change(list);
            if (list.join(",") !== before) {
                w.writeConfig(key, list.join(","));
            }
        }

        var done = false;
        var ps = panels();
        for (var i = 0; i < ps.length; i++) {
            var ids = ps[i].widgetIds;
            for (var j = 0; j < ids.length; j++) {
                var w = ps[i].widgetById(ids[j]);
                if (w.type !== "org.kde.plasma.systemtray") {
                    continue;
                }
                w.currentConfigGroup = ["General"];

                update(w, "extraItems", function (list) {
                    addTo(list, wanted);
                    removeFrom(list, unwanted);
                });
                update(w, "knownItems", function (list) {
                    addTo(list, wanted);
                });
                update(w, "shownItems", function (list) {
                    addTo(list, wanted);
                    removeFrom(list, unwanted);
                });
                update(w, "hiddenItems", function (list) {
                    removeFrom(list, wanted);
                    removeFrom(list, unwanted);
                });

                done = true;
            }
        }
        if (done) {
            print("TRAY_DONE");
        }
    '';

    setTray = pkgs.writeShellApplication {
        name = "plasma-systray-volume";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep ];
        text = ''
            script=$(cat ${trayScript})
            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$script" 2>/dev/null || true)
                if printf '%s' "$out" | grep -q TRAY_DONE; then
                    exit 0
                fi
                sleep 2
            done
            echo "System tray not found after 60 seconds" >&2
            exit 1
        '';
    };
in
{
    systemd.user.services.plasma-systray-volume = {
        Unit = {
            Description = "Show the Volume Scroll tray entry and disable Audio Volume";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe setTray;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
