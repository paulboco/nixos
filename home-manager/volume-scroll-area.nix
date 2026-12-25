# A Plasma panel widget called Volume Scroll Area. It is invisible: it is an empty stretch of the
# bottom panel where the mouse wheel changes the volume. It sits left of the Activities button
# and Toolbox widgets and takes the free space the task manager does not need.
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
# The widget (a "plasmoid") is COPIED into ~/.local/share/plasma/plasmoids/ on every
# activation instead of being linked with home.file. Plasma refuses a widget whose files
# are symlinks into the Nix store ("Path traversal attempt detected").
#
# Adding the widget to the bottom panel, and keeping it left of the Activities button, is
# done at every Plasma login by plasma-panel-widgets.nix.
# Import from home-manager.nix: ./home-manager/volume-scroll-area.nix
{ pkgs, lib, ... }:

let
    widgetId = "local.volumescrollarea";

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
in

{
    home.activation.volumeScrollAreaWidget = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="$HOME/.local/share/plasma/plasmoids/${widgetId}"
        run rm -rf "$dest"
        run mkdir -p "$HOME/.local/share/plasma/plasmoids"
        run cp -rL --no-preserve=mode ${plasmoid} "$dest"
        run chmod -R u+w "$dest"
    '';
}
