# Keep the "Input Method" (virtual keyboard) entry always visible in the system tray.
#
# Plasma stores "Always shown" tray entries in shownItems. This adds
# org.kde.plasma.manage-inputmethod to that list at every Plasma login,
# keeping any entries already there.
{ pkgs, lib, ... }:

let
    trayScript = pkgs.writeText "systray-input-method.js" ''
        var applet = "org.kde.plasma.manage-inputmethod";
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

                var shown = String(w.readConfig("shownItems") || "");
                var shownItems = shown === "" ? [] : shown.split(",");
                if (shownItems.indexOf(applet) === -1) {
                    shownItems.push(applet);
                    w.writeConfig("shownItems", shownItems.join(","));
                }

                var hidden = String(w.readConfig("hiddenItems") || "");
                var hiddenItems = hidden === "" ? [] : hidden.split(",");
                var idx = hiddenItems.indexOf(applet);
                if (idx !== -1) {
                    hiddenItems.splice(idx, 1);
                    w.writeConfig("hiddenItems", hiddenItems.join(","));
                }

                done = true;
            }
        }
        if (done) {
            print("TRAY_DONE");
        }
    '';

    setTray = pkgs.writeShellApplication {
        name = "plasma-systray-input-method";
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
    systemd.user.services.plasma-systray-input-method = {
        Unit = {
            Description = "Keep the Input Method tray entry always shown";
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
