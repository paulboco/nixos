# Declare the Plasma system tray entries (System Tray Settings > General > System Services
# and the other entry lists), at every Plasma login.
#
# Add an applet ID to one of the lists below:
#   shown     "Always shown"
#   enabled   "Shown when relevant" (the default for an enabled entry)
#   hidden    "Always hidden"
#   disabled  "Never show"
#
# The tray stores its entries in the [General] group of its applet config:
#   extraItems  entries that are enabled (a disabled entry is simply not in this list)
#   knownItems  entries Plasma has seen; one that is missing gets switched on as "new"
#   shownItems  entries set to "Always shown"
#   hiddenItems entries set to "Always hidden"
# Entries not named below are left alone.
#
# It changes nothing when the tray already looks like this, so it is safe to run every login.
# Widgets that are not built in (local.volumescroll) are installed by their own modules.
# Import from home-manager.nix: ./home-manager/plasma-systray.nix
{ pkgs, lib, ... }:

let
    # ---------------------------------------------------------------------------------------
    # The entries to declare. This is the only part you normally edit.
    # Each item is an applet ID; the text after # is just a label.
    # ---------------------------------------------------------------------------------------
    tray = {
        shown = [
            "local.volumescroll"                 # Volume Scroll
        ];
        enabled = [ ];
        hidden = [ ];
        disabled = [
            "org.kde.plasma.manage-inputmethod"  # Input Method
            "org.kde.plasma.volume"              # Audio Volume
            "org.kde.plasma.mediacontroller"     # Media Player
            "org.kde.plasma.weather"             # Weather Report
            "org.kde.plasma.brightness"          # Brightness and Color
            "org.kde.plasma.notifications"       # Notifications
        ];
    };

    # ---------------------------------------------------------------------------------------
    # The Plasma script, run inside plasmashell. The lists above are pasted in as JSON.
    # For every system tray found on a panel it works out the four config lists, applies the
    # rules for each declared entry, and writes back only the lists that changed.
    # ---------------------------------------------------------------------------------------
    trayScript = pkgs.writeText "systray.js" ''
        var tray = ${builtins.toJSON tray};

        // For each state: lists the entry is put in, and lists it is taken out of.
        var rules = {
            shown:    { add: ["extraItems", "knownItems", "shownItems"],  remove: ["hiddenItems"] },
            enabled:  { add: ["extraItems", "knownItems"],                remove: ["shownItems", "hiddenItems"] },
            hidden:   { add: ["extraItems", "knownItems", "hiddenItems"], remove: ["shownItems"] },
            disabled: { add: ["knownItems"],                              remove: ["extraItems", "shownItems", "hiddenItems"] }
        };
        var keys = ["extraItems", "knownItems", "shownItems", "hiddenItems"];

        // Reads a comma separated config value as an array; an empty value is an empty array.
        function readList(w, key) {
            var raw = String(w.readConfig(key) || "");
            return raw === "" ? [] : raw.split(",");
        }

        // Adds item to list unless it is already there.
        function addTo(list, item) {
            if (list.indexOf(item) === -1) {
                list.push(item);
            }
        }

        // Removes item from list if it is there.
        function removeFrom(list, item) {
            var idx = list.indexOf(item);
            if (idx !== -1) {
                list.splice(idx, 1);
            }
        }

        // Walk every panel and every widget on it, looking for system trays.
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

                // Load the four lists and remember how they looked before any change.
                var lists = {};
                var before = {};
                keys.forEach(function (key) {
                    lists[key] = readList(w, key);
                    before[key] = lists[key].join(",");
                });

                // Apply the rules for every entry in every state.
                Object.keys(rules).forEach(function (state) {
                    (tray[state] || []).forEach(function (item) {
                        rules[state].add.forEach(function (key) { addTo(lists[key], item); });
                        rules[state].remove.forEach(function (key) { removeFrom(lists[key], item); });
                    });
                });

                // Writes a list back only if it changed, so a login with nothing to do writes nothing.
                keys.forEach(function (key) {
                    if (lists[key].join(",") !== before[key]) {
                        w.writeConfig(key, lists[key].join(","));
                    }
                });

                done = true;
            }
        }
        // The wrapper below waits for this marker to know a tray was found and handled.
        if (done) {
            print("TRAY_DONE");
        }
    '';

    # ---------------------------------------------------------------------------------------
    # The command that runs the script above. plasmashell may still be starting at login, so
    # it retries every 2 seconds for up to 60 seconds until the script reports TRAY_DONE.
    # ---------------------------------------------------------------------------------------
    setTray = pkgs.writeShellApplication {
        name = "plasma-systray";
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
# -------------------------------------------------------------------------------------------
# The user service that runs the command once at every Plasma login, after plasmashell is up.
# -------------------------------------------------------------------------------------------
{
    systemd.user.services.plasma-systray = {
        Unit = {
            Description = "Apply the declared system tray entries";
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
