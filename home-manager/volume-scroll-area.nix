# A Plasma panel widget called Volume Scroll Area. It is invisible: it is an empty stretch of the
# bottom panel where the mouse wheel changes the volume. It sits directly left of the Toolbox
# widget and takes the free space the task manager does not need.
#
# This is NOT volume-scroll-widget.nix. That one is a tray icon. This one has no icon at all.
# The two have different widget ids (local.volumescroll and local.volumescrollarea).
#
# Scrolling: one wheel click changes the volume by 5% (stepPercent in the QML). wpctl (PipeWire)
# is used and the volume is capped at 100%.
#
# Width: the widget asks the panel for areaWidth pixels (800). The panel gives the task manager
# its icons first and the rest goes here. If the task manager icons shrink, lower areaWidth. If
# the area is too small, raise it.
#
# Two parts, like toolbox-widget.nix:
#   1. The widget (a "plasmoid") is COPIED into ~/.local/share/plasma/plasmoids/ on every
#      activation instead of being linked with home.file. Plasma refuses a widget whose files
#      are symlinks into the Nix store ("Path traversal attempt detected").
#   2. At every Plasma login a service adds the widget to the bottom panel if it is missing, and
#      checks that it sits directly left of the Toolbox widget. It changes nothing when the
#      widget is already there. A widget removed by hand comes back.
#
# When the widget is added or out of place, plasmashell is stopped, the saved order (AppletOrder
# in plasma-org.kde.plasma.desktop-appletsrc) is rewritten and plasmashell is started again. The
# panel is gone for a few seconds. See toolbox-widget.nix for why this is needed and why it
# waits until plasmashell has run for 45 seconds.
#
# This service runs after plasma-toolbox.service, so the Toolbox widget is already in its place.
#
# The first time, plasmashell may not know the new widget yet. If it does not show up in the
# panel, log out and in, or run: systemctl --user restart plasma-plasmashell.service
# Import from home-manager.nix: ./home-manager/volume-scroll-area.nix
{ pkgs, lib, ... }:

let
    widgetId = "local.volumescrollarea";
    anchorId = "local.toolbox";

    metadata = pkgs.writeText "volumescrollarea-metadata.json" (builtins.toJSON {
        KPlugin = {
            Id = widgetId;
            Name = "Volume Scroll Area";
            Description = "Empty panel space that changes the volume when you scroll over it";
            Icon = "audio-volume-high";
            Authors = [ { Name = "paulboco"; } ];
        };
        KPackageStructure = "Plasma/Applet";
        X-Plasma-API-Minimum-Version = "6.0";
    });

    mainQml = pkgs.writeText "volumescrollarea-main.qml" ''
        import QtQuick
        import QtQuick.Layouts
        import org.kde.plasma.plasmoid
        import org.kde.plasma.core as PlasmaCore
        import org.kde.plasma.plasma5support as P5Support

        PlasmoidItem {
            id: root

            readonly property string wpctl: "${pkgs.wireplumber}/bin/wpctl"

            // Percent of volume changed per mouse wheel click.
            readonly property int stepPercent: 5
            // Width the scroll area asks the panel for, in pixels.
            readonly property int areaWidth: 800

            property real wheelRemainder: 0
            property int commandCounter: 0

            preferredRepresentation: fullRepresentation
            Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 8
            Layout.minimumHeight: 8
            Layout.preferredWidth: root.areaWidth

            // Runs one command. The counter keeps repeated commands unique.
            P5Support.DataSource {
                id: runner
                engine: "executable"
                connectedSources: []
                onNewData: (source, data) => disconnectSource(source)
            }

            // sign is "+" or "-"
            function changeVolume(sign) {
                root.commandCounter += 1
                runner.connectSource(root.wpctl + " set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ "
                    + root.stepPercent + "%" + sign + " #" + root.commandCounter)
            }

            fullRepresentation: Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 8
                Layout.minimumHeight: 8
                Layout.preferredWidth: root.areaWidth

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: (event) => {
                        // 120 is one wheel click. Touchpads send smaller values.
                        root.wheelRemainder += event.angleDelta.y
                        while (root.wheelRemainder >= 120) {
                            root.wheelRemainder -= 120
                            root.changeVolume("+")
                        }
                        while (root.wheelRemainder <= -120) {
                            root.wheelRemainder += 120
                            root.changeVolume("-")
                        }
                    }
                }
            }
        }
    '';

    plasmoid = pkgs.runCommand "volumescrollarea-plasmoid" { } ''
        mkdir -p $out/contents/ui
        cp ${metadata} $out/metadata.json
        cp ${mainQml} $out/contents/ui/main.qml
    '';

    # Runs inside plasmashell. Adds the widget to the bottom panel if it is missing, then prints
    # one line for the wrapper below:
    #   VOLAREA_OK                           there is no Toolbox widget, nothing to order
    #   VOLAREA_MOVE <panel> <widget> <anchor> the widget was just added, put it before the Toolbox
    #   VOLAREA_CHECK <panel> <widget> <anchor> it exists already, the wrapper checks the saved order
    # Plasma reports index = -1 for existing widgets, so the order is read from the config file.
    panelScript = pkgs.writeText "volumescrollarea-panel.js" ''
        var wantedType = "${widgetId}";
        var anchorType = "${anchorId}";

        var result = "";
        var ps = panels();
        for (var i = 0; i < ps.length && result === ""; i++) {
            var panel = ps[i];
            if (panel.location !== "bottom") {
                continue;
            }

            var oursId = -1;
            var anchorWidgetId = -1;
            var ids = panel.widgetIds;
            for (var j = 0; j < ids.length; j++) {
                var w = panel.widgetById(ids[j]);
                if (w.type === wantedType) {
                    oursId = ids[j];
                } else if (w.type === anchorType) {
                    anchorWidgetId = ids[j];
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

            if (anchorWidgetId === -1) {
                result = "VOLAREA_OK";
            } else if (added) {
                result = "VOLAREA_MOVE " + panel.id + " " + oursId + " " + anchorWidgetId;
            } else {
                result = "VOLAREA_CHECK " + panel.id + " " + oursId + " " + anchorWidgetId;
            }
        }
        if (result !== "") {
            print(result);
        }
    '';

    addToPanel = pkgs.writeShellApplication {
        name = "plasma-volume-scroll-area";
        runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep pkgs.procps pkgs.libnotify pkgs.kdePackages.kconfig ];
        text = ''
            script=$(cat ${panelScript})

            # Puts widget $2 directly before widget $3 in the saved order of panel $1.
            # plasmashell is stopped while the file is changed, so it cannot write over it.
            move_widget() {
                local panel=$1 ours=$2 anchor=$3
                local file=plasma-org.kde.plasma.desktop-appletsrc
                local order new="" id
                local -a parts

                # Do not stop plasmashell while it is still starting up (see toolbox-widget.nix).
                timeout 5 notify-send --app-name "Volume Scroll Area" --icon dialog-information \
                    --expire-time 0 \
                    "Setting up the Volume Scroll Area widget" \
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
                    if [ "$id" = "$anchor" ]; then
                        new="''${new:+$new;}$ours"
                    fi
                    new="''${new:+$new;}$id"
                done

                # Only write when the anchor was found, so a surprise never empties the list.
                if [[ ";$new;" == *";$ours;$anchor;"* ]]; then
                    kwriteconfig6 --file "$file" --group Containments --group "$panel" \
                        --group General --key AppletOrder "$new"
                fi

                systemctl --user start plasma-plasmashell.service
            }

            for _ in $(seq 1 30); do
                out=$(busctl --user call org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell evaluateScript s "$script" 2>/dev/null || true)
                state=$(printf '%s' "$out" | grep -oE 'VOLAREA_(OK|(MOVE|CHECK) [0-9]+ [0-9]+ [0-9]+)' || true)
                case "$state" in
                    VOLAREA_OK)
                        exit 0
                        ;;
                    VOLAREA_MOVE*)
                        read -r _ panel ours anchor <<< "$state"
                        move_widget "$panel" "$ours" "$anchor"
                        exit 0
                        ;;
                    VOLAREA_CHECK*)
                        read -r _ panel ours anchor <<< "$state"
                        order=$(kreadconfig6 --file plasma-org.kde.plasma.desktop-appletsrc \
                            --group Containments --group "$panel" --group General \
                            --key AppletOrder)
                        if [[ ";$order;" != *";$ours;$anchor;"* ]]; then
                            move_widget "$panel" "$ours" "$anchor"
                        fi
                        exit 0
                        ;;
                esac
                sleep 2
            done
            echo "Could not add the Volume Scroll Area widget to the bottom panel after 60 seconds" >&2
            exit 1
        '';
    };
in

{
    home.activation.volumeScrollAreaWidget = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="$HOME/.local/share/plasma/plasmoids/${widgetId}"
        run rm -rf "$dest"
        run mkdir -p "$HOME/.local/share/plasma/plasmoids"
        run cp -rL --no-preserve=mode ${plasmoid} "$dest"
        run chmod -R u+w "$dest"
    '';

    # One-shot user service, run at each Plasma login, after the Toolbox widget is in place
    systemd.user.services.plasma-volume-scroll-area = {
        Unit = {
            Description = "Add the Volume Scroll Area widget to the bottom panel";
            After = [ "plasma-workspace.target" "plasma-toolbox.service" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe addToPanel;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
