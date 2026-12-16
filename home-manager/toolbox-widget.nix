# A Plasma panel widget called Toolbox, with one icon. Click it and a popup shows four launchers:
#
#     [ Calc ]  [ Writer ]
#     ------------------------
#     [ GIMP ]  [ Inkscape ]
#
# The launchers are icon only (the name shows as a tooltip). A click starts the app and closes the popup.
# The apps are installed in modules/user-packages.nix.
#
# Two parts:
#   1. The widget (a "plasmoid") is COPIED into ~/.local/share/plasma/plasmoids/ on every
#      activation instead of being linked with home.file. Plasma refuses a widget whose files
#      are symlinks into the Nix store ("Path traversal attempt detected"), like
#      volume-scroll-widget.nix.
#   2. At every Plasma login a service adds the widget to the bottom panel if it is missing, and
#      checks that it sits directly left of the system tray. It changes nothing when the widget
#      is already there, so it is safe to run every login. A widget removed by hand comes back.
#
# Why plasmashell is restarted: Plasma 6.6 does not move widgets that exist already (the
# scripting "index" setter does nothing, and "index" reads -1). The order is saved as a list of
# widget ids (AppletOrder in plasma-org.kde.plasma.desktop-appletsrc) which Plasma reads at
# startup. So when the widget is out of place, the service stops plasmashell, rewrites that list
# and starts plasmashell again. The panel is gone for a few seconds. This only happens when the
# widget was just added or was moved, never at a normal login (the saved order is checked first).
# That restart waits until plasmashell has run for 45 seconds. Stopping it earlier can deadlock
# its clipboard thread (KDE code, seen with KF6 6.32 / Plasma 6.8.4) and leave the screen black
# for 40 seconds.
#
# The first time, plasmashell may not know the new widget yet. If it does not show up in the
# panel, log out and in, or run: systemctl --user restart plasma-plasmashell.service
#
# The apps are started through their command names (found through PATH, like the panel
# launchers), inside setsid so they keep running if plasmashell restarts.
# Import from home-manager.nix: ./home-manager/toolbox-widget.nix
{ pkgs, lib, ... }:

let
    widgetId = "local.toolbox";

    metadata = pkgs.writeText "toolbox-metadata.json" (builtins.toJSON {
        KPlugin = {
            Id = widgetId;
            Name = "Toolbox";
            Description = "Launchers for Calc, Writer, GIMP and Inkscape";
            Icon = "applications-utilities";
            Category = "Utilities";
            Authors = [ { Name = "paulboco"; } ];
        };
        KPackageStructure = "Plasma/Applet";
        X-Plasma-API-Minimum-Version = "6.0";
    });

    mainQml = pkgs.writeText "toolbox-main.qml" ''
        import QtQuick
        import QtQuick.Layouts
        import QtQuick.Controls as QQC2
        import org.kde.plasma.plasmoid
        import org.kde.plasma.components as PlasmaComponents3
        import org.kde.plasma.plasma5support as P5Support
        import org.kde.kirigami as Kirigami

        PlasmoidItem {
            id: root

            readonly property string setsid: "${pkgs.util-linux}/bin/setsid"
            property int seq: 0

            // The launchers. To add or change one, edit these lists (icon is an icon theme
            // name, command is run through the shell).
            readonly property var topRow: [
                { name: "Calc",   icon: "libreoffice-calc",   command: "libreoffice --calc" },
                { name: "Writer", icon: "libreoffice-writer", command: "libreoffice --writer" }
            ]
            readonly property var bottomRow: [
                { name: "GIMP",     icon: "gimp",                command: "gimp" },
                { name: "Inkscape", icon: "org.inkscape.Inkscape", command: "inkscape" }
            ]

            // The widget has a full representation only, so in the panel Plasma shows this icon
            // and opens the popup when it is clicked.
            Plasmoid.icon: "applications-utilities"
            toolTipMainText: "Toolbox"
            toolTipSubText: "Calc, Writer, GIMP, Inkscape"

            // Runs one command. The counter keeps repeated commands unique.
            P5Support.DataSource {
                id: runner
                engine: "executable"
                connectedSources: []
                onNewData: (source, data) => disconnectSource(source)
            }

            function launch(command) {
                root.seq += 1
                runner.connectSource(root.setsid + " -f " + command + " >/dev/null 2>&1 #" + root.seq)
                root.expanded = false
            }

            // One launcher button, used by both rows.
            Component {
                id: launcherButton

                PlasmaComponents3.ToolButton {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: root.buttonSize
                    Layout.preferredHeight: root.buttonSize

                    // Icon only, the same size as the task manager icons (medium).
                    // The name shows as a tooltip on hover.
                    icon.name: modelData.icon
                    icon.width: Kirigami.Units.iconSizes.medium
                    icon.height: Kirigami.Units.iconSizes.medium
                    display: QQC2.AbstractButton.IconOnly

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: modelData.name
                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

                    onClicked: root.launch(modelData.command)
                }
            }

            // Two buttons side by side. The popup is sized to exactly this, otherwise Plasma
            // falls back to its own much wider default popup size.
            readonly property real buttonSize: Kirigami.Units.gridUnit * 2.5
            readonly property real popupWidth: root.buttonSize * 2 + Kirigami.Units.smallSpacing

            fullRepresentation: ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                Layout.minimumWidth: root.popupWidth
                Layout.preferredWidth: root.popupWidth
                Layout.maximumWidth: root.popupWidth

                // Top row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: root.topRow
                        delegate: launcherButton
                    }
                }

                // Horizontal line
                Kirigami.Separator {
                    Layout.fillWidth: true
                }

                // Bottom row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: root.bottomRow
                        delegate: launcherButton
                    }
                }
            }
        }
    '';

    plasmoid = pkgs.runCommand "toolbox-plasmoid" { } ''
        mkdir -p $out/contents/ui
        cp ${metadata} $out/metadata.json
        cp ${mainQml} $out/contents/ui/main.qml
    '';

    # Runs inside plasmashell. Adds the widget to the bottom panel if it is missing, then prints
    # one line for the wrapper below:
    #   TOOLBOX_OK                           there is no tray, nothing to order
    #   TOOLBOX_MOVE <panel> <widget> <tray> the widget was just added, put it before the tray
    #   TOOLBOX_CHECK <panel> <widget> <tray> it exists already, the wrapper checks the saved order
    # panel.widgetIds is sorted by widget id, not by position on the panel, and Plasma reports
    # index = -1 for existing widgets. So the script cannot tell the order. The wrapper reads it
    # from AppletOrder in the config file instead.
    panelScript = pkgs.writeText "toolbox-panel.js" ''
        var wantedType = "${widgetId}";
        var trayType = "org.kde.plasma.systemtray";

        var result = "";
        var ps = panels();
        for (var i = 0; i < ps.length && result === ""; i++) {
            var panel = ps[i];
            if (panel.location !== "bottom") {
                continue;
            }

            var oursId = -1;
            var trayId = -1;
            var ids = panel.widgetIds;
            for (var j = 0; j < ids.length; j++) {
                var w = panel.widgetById(ids[j]);
                if (w.type === wantedType) {
                    oursId = ids[j];
                } else if (w.type === trayType) {
                    trayId = ids[j];
                }
            }

            var added = false;
            if (oursId === -1) {
                var created = panel.addWidget(wantedType);
                if (!created) {
                    // plasmashell does not know the widget yet, try again
                    continue;
                }
                oursId = created.id;
                added = true;
            }

            if (trayId === -1) {
                result = "TOOLBOX_OK";
            } else if (added) {
                result = "TOOLBOX_MOVE " + panel.id + " " + oursId + " " + trayId;
            } else {
                result = "TOOLBOX_CHECK " + panel.id + " " + oursId + " " + trayId;
            }
        }
        if (result !== "") {
            print(result);
        }
    '';

    addToPanel = pkgs.writeShellApplication {
        name = "plasma-toolbox";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep pkgs.procps pkgs.libnotify pkgs.kdePackages.kconfig ];
        text = ''
            script=$(cat ${panelScript})

            # Puts widget $2 directly before widget $3 in the saved order of panel $1.
            # plasmashell is stopped while the file is changed, so it cannot write over it.
            move_widget() {
                local panel=$1 ours=$2 tray=$3
                local file=plasma-org.kde.plasma.desktop-appletsrc
                local order new="" id
                local -a parts

                # Do not stop plasmashell while it is still starting up. Stopping it in the
                # first seconds after a cold boot can deadlock its clipboard thread and leave
                # the screen black for 40 seconds (systemd then kills it). So wait until it has
                # run for 45 seconds. If it still does not stop, kill it after 10 seconds.
                # The notification never expires. It disappears when plasmashell restarts below,
                # because plasmashell is the notification server.
                timeout 5 notify-send --app-name "Toolbox widget" --icon dialog-information \
                    --expire-time 0 \
                    "Setting up the Toolbox widget" \
                    "The panel will refresh briefly in under a minute." || true
                pid=$(systemctl --user show -p MainPID --value plasma-plasmashell.service)
                if [ "$pid" != "0" ]; then
                    age=$(ps -o etimes= -p "$pid" | tr -d ' ' || true)
                    if [ -z "$age" ]; then
                        age=0
                    fi
                    if [ "$age" -lt 45 ]; then
                        sleep $((45 - age))
                    fi
                fi
                if ! timeout 10 systemctl --user stop plasma-plasmashell.service; then
                    systemctl --user kill --signal=SIGKILL plasma-plasmashell.service || true
                    systemctl --user stop plasma-plasmashell.service || true
                fi

                order=$(kreadconfig6 --file "$file" --group Containments --group "$panel" \
                    --group General --key AppletOrder)
                IFS=';' read -ra parts <<< "$order"
                for id in "''${parts[@]}"; do
                    if [ "$id" = "$ours" ]; then
                        continue
                    fi
                    if [ "$id" = "$tray" ]; then
                        new="''${new:+$new;}$ours"
                    fi
                    new="''${new:+$new;}$id"
                done

                # Only write when the tray was found, so a surprise never empties the list.
                if [[ ";$new;" == *";$ours;$tray;"* ]]; then
                    kwriteconfig6 --file "$file" --group Containments --group "$panel" \
                        --group General --key AppletOrder "$new"
                fi

                systemctl --user start plasma-plasmashell.service
            }

            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$script" 2>/dev/null || true)
                state=$(printf '%s' "$out" | grep -oE 'TOOLBOX_(OK|(MOVE|CHECK) [0-9]+ [0-9]+ [0-9]+)' || true)
                case "$state" in
                    TOOLBOX_OK)
                        exit 0
                        ;;
                    TOOLBOX_MOVE*)
                        read -r _ panel ours tray <<< "$state"
                        move_widget "$panel" "$ours" "$tray"
                        exit 0
                        ;;
                    TOOLBOX_CHECK*)
                        read -r _ panel ours tray <<< "$state"
                        order=$(kreadconfig6 --file plasma-org.kde.plasma.desktop-appletsrc \
                            --group Containments --group "$panel" --group General \
                            --key AppletOrder)
                        if [[ ";$order;" != *";$ours;$tray;"* ]]; then
                            move_widget "$panel" "$ours" "$tray"
                        fi
                        exit 0
                        ;;
                esac
                sleep 2
            done
            echo "Could not add the Toolbox widget to the bottom panel after 60 seconds" >&2
            exit 1
        '';
    };
in

{
    home.activation.toolboxWidget = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="$HOME/.local/share/plasma/plasmoids/${widgetId}"
        run rm -rf "$dest"
        run mkdir -p "$HOME/.local/share/plasma/plasmoids"
        run cp -rL --no-preserve=mode ${plasmoid} "$dest"
        run chmod -R u+w "$dest"
    '';

    # One-shot user service, run at each Plasma login
    systemd.user.services.plasma-toolbox = {
        Unit = {
            Description = "Add the Toolbox widget to the bottom panel";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe addToPanel;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
