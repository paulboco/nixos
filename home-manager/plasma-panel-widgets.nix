# Puts the Volume Scroll Area, Activities button and Toolbox widgets in the bottom panel, directly
# left of the system tray, at every Plasma login:
#
#     [ task manager ... ] [ Volume Scroll Area ] [ Activities button ] [ Toolbox ] [ tray ] [ clock ] [ minimize all ]
#
# The Activities button comes with Plasma and is set to show only the icon, no activity name. The other two are installed by volume-scroll-area.nix
# and toolbox-widget.nix.
#
# Why this is more than "add the widget": the scripting "index" of a widget reads the saved
# order, which lags the live panel (it was also dead before Plasma 6.8, KDE bug 523675), and
# addWidget always appends at the right end. So the order is built the other way round: add the
# three widgets, then remove everything that belongs to their right (the tray and the widgets after it) and add
# those back in the same order. Plasmashell is never stopped, so there is no restart and no wait.
#
# What is "to the right": panel.widgetIds is sorted by widget id, not by position, so the script
# cannot tell the order. The wrapper reads it from AppletOrder in
# plasma-org.kde.plasma.desktop-appletsrc and passes the ids from the tray onwards to the script.
#
# It changes nothing when all three widgets exist, the saved order is already
# "...;volumearea;activities;toolbox;tray;..." and there is at most one Minimize All widget, last on the
# panel, so a normal login is a no-op.
#
# Minimize All (or Peek at Desktop, Plasma's default) is handled by type, not by saved position:
# every copy on the panel is removed and one Minimize All is added at the right end, after the
# tail. plasma-minimize-all.nix can run before this service and leave a copy left of the tray,
# outside the saved tail.
#
# The order is rebuilt on the first login, and when a widget was removed or moved by hand.
#
# The tray, clock and Minimize All widgets are new widgets after a rebuild, with default
# settings. plasma-systray, plasma-clock and plasma-minimize-all run after this service
# (Before= below) and apply their settings to the new ones. Anything set by hand in those
# three widgets is lost when the order is rebuilt.
#
# The first time, plasmashell may not know the new widgets yet. This service retries for
# 60 seconds. If they still do not show up, log out and in.
# Import from home-manager.nix: ./home-manager/plasma-panel-widgets.nix
{ pkgs, lib, ... }:

let
    volumeType = "local.volumescrollarea";
    activitiesType = "org.kde.plasma.showActivityManager";
    toolboxType = "local.toolbox";
    trayType = "org.kde.plasma.systemtray";

    # Minimize All Windows is the wanted widget. Peek at Desktop is Plasma's default in its place.
    minimizeType = "org.kde.plasma.minimizeall";
    minimizeTypes = [ minimizeType "org.kde.plasma.showdesktop" ];

    # Runs inside plasmashell. Finds the bottom panel and prints one line for the wrapper below:
    #   PANELW_STATE <panel> <volume area> <activities> <toolbox> <tray> <minimize count> <newest minimize>
    # Each id is -1 when it is not there. "minimize" counts Minimize All and Peek at Desktop.
    inspectScript = pkgs.writeText "panel-widgets-inspect.js" ''
        var volumeType = "${volumeType}";
        var activitiesType = "${activitiesType}";
        var toolboxType = "${toolboxType}";
        var trayType = "${trayType}";
        var minimizeTypes = ${builtins.toJSON minimizeTypes};

        var result = "";
        var ps = panels();
        for (var i = 0; i < ps.length && result === ""; i++) {
            var panel = ps[i];
            if (panel.location !== "bottom") {
                continue;
            }

            var volumeId = -1;
            var activitiesId = -1;
            var toolboxId = -1;
            var trayId = -1;
            var minimizeCount = 0;
            var minimizeId = -1;
            var ids = panel.widgetIds;
            for (var j = 0; j < ids.length; j++) {
                var w = panel.widgetById(ids[j]);
                if (minimizeTypes.indexOf(w.type) !== -1) {
                    minimizeCount++;
                    minimizeId = Math.max(minimizeId, Number(ids[j]));
                } else if (w.type === volumeType) {
                    volumeId = ids[j];
                } else if (w.type === activitiesType) {
                    w.currentConfigGroup = ["General"];
                    w.writeConfig("showActivityName", false);
                    activitiesId = ids[j];
                } else if (w.type === toolboxType) {
                    toolboxId = ids[j];
                } else if (w.type === trayType) {
                    trayId = ids[j];
                }
            }
            result = "PANELW_STATE " + panel.id + " " + volumeId + " " + activitiesId + " " + toolboxId + " " + trayId
                + " " + minimizeCount + " " + minimizeId;
        }
        if (result !== "") {
            print(result);
        }
    '';

    # Runs inside plasmashell, after the wrapper has put "var panelId = N; var tailIds = [...];"
    # in front of it. tailIds are the widgets from the tray onwards, in their saved order.
    #   1. Add the three widgets first. If plasmashell does not know one yet, undo and report
    #      PANELW_RETRY before anything else was touched, so a retry starts from the same state.
    #   2. Remove the old copies of the three widgets, if there were any.
    #   3. Remember the types of the tail widgets, remove them, and add them back in order.
    # The three new widgets were appended last, so they now sit in front of the re-added tail.
    fixScript = pkgs.writeText "panel-widgets-fix.js" ''
        var volumeType = "${volumeType}";
        var activitiesType = "${activitiesType}";
        var toolboxType = "${toolboxType}";
        var minimizeType = "${minimizeType}";
        var minimizeTypes = ${builtins.toJSON minimizeTypes};

        var target = null;
        var ps = panels();
        for (var i = 0; i < ps.length; i++) {
            if (Number(ps[i].id) === panelId) {
                target = ps[i];
            }
        }

        if (target === null) {
            print("PANELW_RETRY");
        } else {
            // Added in panel order, left to right
            var ownTypes = [volumeType, activitiesType, toolboxType];
            var added = [];
            for (var a = 0; a < ownTypes.length; a++) {
                var w = target.addWidget(ownTypes[a]);
                if (!w) {
                    break;
                }
                if (ownTypes[a] === activitiesType) {
                    w.currentConfigGroup = ["General"];
                    w.writeConfig("showActivityName", false);
                }
                added.push(w);
            }

            if (added.length < ownTypes.length) {
                // plasmashell does not know a widget yet. Undo, then the wrapper tries again.
                for (var u = 0; u < added.length; u++) {
                    added[u].remove();
                }
                print("PANELW_RETRY");
            } else {
                // Old copies of the three widgets (a second one would be a duplicate)
                var newIds = added.map(function (x) { return x.id; });
                var ids = target.widgetIds;
                for (var j = 0; j < ids.length; j++) {
                    if (newIds.indexOf(ids[j]) !== -1) {
                        continue;
                    }
                    var old = target.widgetById(ids[j]);
                    if (old && ownTypes.indexOf(old.type) !== -1) {
                        old.remove();
                    }
                }

                // Every Minimize All and Peek at Desktop widget on the panel goes, wherever it
                // sits (one can be left of the tray, outside the saved tail). One Minimize All
                // is added at the very right end after the tail, if the panel had any.
                var hadMinimize = false;
                var current = target.widgetIds;
                for (var p = 0; p < current.length; p++) {
                    var mw = target.widgetById(current[p]);
                    if (mw && minimizeTypes.indexOf(mw.type) !== -1) {
                        mw.remove();
                        hadMinimize = true;
                    }
                }

                // Types of the tail, in saved order. A saved id that no longer exists is skipped.
                var tailTypes = [];
                var tailWidgets = [];
                for (var k = 0; k < tailIds.length; k++) {
                    var t = target.widgetById(tailIds[k]);
                    if (t && ownTypes.indexOf(t.type) === -1
                            && minimizeTypes.indexOf(t.type) === -1) {
                        tailTypes.push(t.type);
                        tailWidgets.push(t);
                    }
                }
                for (var m = 0; m < tailWidgets.length; m++) {
                    tailWidgets[m].remove();
                }

                var failed = 0;
                for (var n = 0; n < tailTypes.length; n++) {
                    if (!target.addWidget(tailTypes[n])) {
                        failed++;
                    }
                }
                if (hadMinimize && !target.addWidget(minimizeType)) {
                    failed++;
                }
                print("PANELW_DONE " + tailTypes.length + " " + failed);
            }
        }
    '';

    arrangePanel = pkgs.writeShellApplication {
        name = "plasma-panel-widgets";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep pkgs.kdePackages.kconfig ];
        text = ''
            inspect=$(cat ${inspectScript})
            fix=$(cat ${fixScript})
            file=plasma-org.kde.plasma.desktop-appletsrc

            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$inspect" 2>/dev/null || true)
                state=$(printf '%s' "$out" | grep -oE 'PANELW_STATE [0-9]+ -?[0-9]+ -?[0-9]+ -?[0-9]+ -?[0-9]+ [0-9]+ -?[0-9]+' || true)
                if [ -z "$state" ]; then
                    sleep 2
                    continue
                fi
                read -r _ panel volume activities_button toolbox tray minimize_count minimize_id <<< "$state"

                order=$(kreadconfig6 --file "$file" --group Containments --group "$panel" \
                    --group General --key AppletOrder)

                # A normal login: all three widgets exist, the saved order is right, and the panel has
                # at most one Minimize All, which is the last widget.
                if [ "$volume" != "-1" ] && [ "$activities_button" != "-1" ] && [ "$toolbox" != "-1" ]; then
                    if [ "$tray" = "-1" ]; then
                        exit 0
                    fi
                    if [[ ";$order;" == *";$volume;$activities_button;$toolbox;$tray;"* ]]; then
                        if [ "$minimize_count" = "0" ] \
                            || { [ "$minimize_count" = "1" ] && [ "''${order##*;}" = "$minimize_id" ]; }; then
                            exit 0
                        fi
                    fi
                fi

                # The widgets from the tray onwards, in saved order. Empty when there is no
                # tray, or when the saved list does not know it (the three widgets then simply
                # go to the right end).
                tail_ids=""
                if [ "$tray" != "-1" ]; then
                    seen=0
                    IFS=';' read -ra parts <<< "$order"
                    for id in "''${parts[@]}"; do
                        if [ "$id" = "$tray" ]; then
                            seen=1
                        fi
                        if [ "$seen" = 1 ] && [[ "$id" =~ ^[0-9]+$ ]]; then
                            tail_ids="''${tail_ids:+$tail_ids,}$id"
                        fi
                    done
                    if [ "$seen" = 0 ]; then
                        echo "Tray $tray is not in AppletOrder of panel $panel, adding the widgets at the right end" >&2
                    fi
                fi

                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s \
                    "var panelId = $panel; var tailIds = [$tail_ids]; $fix" 2>/dev/null || true)
                case "$out" in
                    *PANELW_DONE*)
                        failed=$(printf '%s' "$out" | grep -oE 'PANELW_DONE [0-9]+ [0-9]+' | cut -d' ' -f3)
                        if [ "$failed" != "0" ]; then
                            echo "$failed widget(s) after the Toolbox could not be added back" >&2
                            exit 1
                        fi
                        exit 0
                        ;;
                esac
                sleep 2
            done
            echo "Could not arrange the bottom panel widgets after 60 seconds" >&2
            exit 1
        '';
    };
in
{
    # One-shot user service, run at each Plasma login. Before= makes the services that set up
    # the tray, clock and Minimize All widgets wait for this one, so they configure the widgets
    # that stay. It is ordering only: if this service fails, they still run.
    systemd.user.services.plasma-panel-widgets = {
        Unit = {
            Description = "Place the Volume Scroll Area, Activities button and Toolbox left of the system tray";
            After = [ "plasma-workspace.target" ];
            Before = [ "plasma-systray.service" "plasma-clock.service" "plasma-minimize-all.service" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe arrangePanel;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
