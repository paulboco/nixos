{ pkgs, lib, ... }:

# A minimal Plasma tray widget: scroll over its icon to change the volume.
# It follows "Invert scroll direction", because Qt already passes the inverted wheel
# direction through and the widget uses it as is.
# Volume is changed with wpctl (PipeWire), 2% per wheel click, capped at 100%.
#
# Right click menu: Mute / unmute, and set the volume to 25%, 50% or 75%.
# The icon shows the mute state. It is checked once a second, and again right after
# each action, so a click shows at once.
#
# The widget is COPIED into ~/.local/share/plasma/plasmoids/ on every activation instead
# of being linked with home.file. Plasma refuses a widget whose files are symlinks into
# the Nix store ("Path traversal attempt detected"), and home.file always makes symlinks.
#
# The widget has no full representation on purpose. Plasma then draws the direct children
# of the widget (the icon and the scroll area), and the tray forwards wheel events to the
# MouseArea that covers the whole widget.
#
# Plasma loads it from there at login. plasma-systray-volume.nix turns the tray entry on,
# sets it to Always shown and disables the built-in Audio Volume entry.
# Import from home-manager.nix: ./home-manager/volume-scroll-widget.nix

let
    metadata = pkgs.writeText "volumescroll-metadata.json" (builtins.toJSON {
        KPlugin = {
            Id = "local.volumescroll";
            Name = "Volume Scroll";
            Description = "Scroll over the icon to change the volume";
            Icon = "audio-volume-high";
            Authors = [ { Name = "paulboco"; } ];
        };
        KPackageStructure = "Plasma/Applet";
        X-Plasma-API-Minimum-Version = "6.0";
        X-Plasma-NotificationArea = "true";
        X-Plasma-NotificationAreaCategory = "Hardware";
    });

    mainQml = pkgs.writeText "volumescroll-main.qml" ''
        import QtQuick
        import org.kde.plasma.plasmoid
        import org.kde.plasma.core as PlasmaCore
        import org.kde.plasma.plasma5support as P5Support
        import org.kde.kirigami as Kirigami

        PlasmoidItem {
            id: root

            readonly property string wpctl: "${pkgs.wireplumber}/bin/wpctl"
            property real wheelAcc: 0
            property int seq: 0
            property bool muted: false
            // The poller ignores results until this time (ms since epoch). A poll that was
            // already running when an action started can finish after it with the old state.
            property double quietUntil: 0

            Plasmoid.icon: root.muted ? "audio-volume-muted" : "audio-volume-high"
            Plasmoid.status: PlasmaCore.Types.ActiveStatus
            toolTipMainText: "Volume"
            toolTipSubText: "Scroll to change"

            // Runs one wpctl command. The counter keeps repeated commands unique.
            P5Support.DataSource {
                id: runner
                engine: "executable"
                connectedSources: []
                onNewData: (source, data) => {
                    // Every command below ends with get-volume, so the mute state
                    // updates right after a click, without waiting for the poller.
                    const out = data["stdout"] || ""
                    if (out.indexOf("Volume:") !== -1) {
                        root.muted = out.indexOf("[MUTED]") !== -1
                    }
                    root.quietUntil = Date.now() + 1000
                    disconnectSource(source)
                }
            }

            // Reads the mute state once a second, so changes made anywhere show up too.
            // wpctl prints e.g. "Volume: 0.50 [MUTED]" when muted.
            P5Support.DataSource {
                id: poller
                engine: "executable"
                interval: 1000
                connectedSources: [root.wpctl + " get-volume @DEFAULT_AUDIO_SINK@"]
                onNewData: (source, data) => {
                    if (Date.now() < root.quietUntil) {
                        return
                    }
                    root.muted = (data["stdout"] || "").indexOf("[MUTED]") !== -1
                }
            }

            function wp(args) {
                root.seq += 1
                root.quietUntil = Date.now() + 1500
                runner.connectSource(root.wpctl + " " + args + "; " + root.wpctl + " get-volume @DEFAULT_AUDIO_SINK@ #" + root.seq)
            }

            function change(step) {
                wp("set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ " + step)
            }

            Plasmoid.contextualActions: [
                PlasmaCore.Action {
                    text: "Mute / unmute"
                    icon.name: "audio-volume-muted"
                    onTriggered: root.wp("set-mute @DEFAULT_AUDIO_SINK@ toggle")
                },
                PlasmaCore.Action {
                    text: "Set volume to 25%"
                    icon.name: "audio-volume-low"
                    onTriggered: root.wp("set-volume @DEFAULT_AUDIO_SINK@ 25%")
                },
                PlasmaCore.Action {
                    text: "Set volume to 50%"
                    icon.name: "audio-volume-medium"
                    onTriggered: root.wp("set-volume @DEFAULT_AUDIO_SINK@ 50%")
                },
                PlasmaCore.Action {
                    text: "Set volume to 75%"
                    icon.name: "audio-volume-high"
                    onTriggered: root.wp("set-volume @DEFAULT_AUDIO_SINK@ 75%")
                }
            ]

            // The widget has no full representation, so Plasma shows these direct children
            // (the tray sizes the whole widget). The tray finds this MouseArea and forwards
            // wheel events to it, so it must cover the whole widget.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton

                onWheel: wheel => {
                    root.wheelAcc += wheel.angleDelta.y
                    // 120 is one wheel click. Trackball scrolling can send smaller values.
                    while (root.wheelAcc >= 120) {
                        root.wheelAcc -= 120
                        root.change("2%+")
                    }
                    while (root.wheelAcc <= -120) {
                        root.wheelAcc += 120
                        root.change("2%-")
                    }
                }

                Kirigami.Icon {
                    anchors.fill: parent
                    source: root.muted ? "audio-volume-muted" : "audio-volume-high"
                }
            }
        }
    '';

    plasmoid = pkgs.runCommand "volumescroll-plasmoid" { } ''
        mkdir -p $out/contents/ui
        cp ${metadata} $out/metadata.json
        cp ${mainQml} $out/contents/ui/main.qml
    '';
in

{
    home.activation.volumeScrollWidget = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="$HOME/.local/share/plasma/plasmoids/local.volumescroll"
        run rm -rf "$dest"
        run mkdir -p "$HOME/.local/share/plasma/plasmoids"
        run cp -rL --no-preserve=mode ${plasmoid} "$dest"
        run chmod -R u+w "$dest"
    '';
}
