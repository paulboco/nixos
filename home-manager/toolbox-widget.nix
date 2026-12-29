# A Plasma panel widget called Toolbox, with one icon. Click it and a popup shows ten launchers:
#
#     [ Calc ]  [ Writer ]
#     ------------------------
#     [ GIMP ]  [ Inkscape ]
#     ------------------------
#     [ Kate ]  [ Sublime Merge ]
#     ------------------------
#     [ Onboard ]  [ KCalc ]
#     ------------------------
#     [ Kdenlive ]
#     ------------------------
#     [ Night Light ]
#
# The launchers are icon only (the name shows as a tooltip). A click starts the app and closes the popup.
# The office and graphics apps, KCalc and Kdenlive are installed in modules/user-packages.nix, Kate in
# configuration.nix, Sublime Merge in modules/sublime.nix (the stock sublime-merge package) and
# Onboard in modules/onboard.nix (onboard-x11 is the launcher that works under Wayland).
# The night-light command comes from night-light.nix.
#
# The widget (a "plasmoid") is COPIED into ~/.local/share/plasma/plasmoids/ on every
# activation instead of being linked with home.file. Plasma refuses a widget whose files
# are symlinks into the Nix store ("Path traversal attempt detected"), like
# volume-scroll-widget.nix.
#
# Adding the widget to the bottom panel, and keeping it directly left of the system tray, is
# done at every Plasma login by plasma-panel-widgets.nix.
#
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
            Description = "Launchers for Calc, Writer, GIMP, Inkscape, Kate, Sublime Merge, Onboard, KCalc, Kdenlive and Night Light";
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
            readonly property var devRow: [
                { name: "Kate",          icon: "kate",          command: "kate" },
                { name: "Sublime Merge", icon: "sublime-merge", command: "sublime_merge" }
            ]
            // onboard-x11 runs Onboard under XWayland, see modules/onboard.nix.
            readonly property var keyboardRow: [
                { name: "Onboard", icon: "input-keyboard", command: "onboard-x11" },
                { name: "KCalc",   icon: "accessories-calculator", command: "kcalc" }
            ]
            readonly property var videoRow: [
                { name: "Kdenlive", icon: "kdenlive", command: "kdenlive" }
            ]
            // Toggles, see night-light.nix.
            readonly property var nightRow: [
                { name: "Night Light", icon: "redshift-status-on", command: "night-light" }
            ]

            // The widget has a full representation only, so in the panel Plasma shows this icon
            // and opens the popup when it is clicked.
            Plasmoid.icon: "applications-utilities-symbolic"
            toolTipMainText: "Toolbox"
            toolTipSubText: "Calc, Writer, GIMP, Inkscape, Kate, Sublime Merge, Onboard, KCalc, Kdenlive, Night Light"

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

            // One launcher button, used by all rows.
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

                // Horizontal line
                Kirigami.Separator {
                    Layout.fillWidth: true
                }

                // Kate and Sublime Merge row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: root.devRow
                        delegate: launcherButton
                    }
                }

                // Horizontal line
                Kirigami.Separator {
                    Layout.fillWidth: true
                }

                // Onboard and KCalc row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: root.keyboardRow
                        delegate: launcherButton
                    }
                }

                // Horizontal line
                Kirigami.Separator {
                    Layout.fillWidth: true
                }

                // Kdenlive row. The empty item keeps the button the same size as the others.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: root.videoRow
                        delegate: launcherButton
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.buttonSize
                        Layout.preferredHeight: root.buttonSize
                    }
                }

                // Horizontal line
                Kirigami.Separator {
                    Layout.fillWidth: true
                }

                // Night Light row. The empty item keeps the button the same size as the others.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: root.nightRow
                        delegate: launcherButton
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.buttonSize
                        Layout.preferredHeight: root.buttonSize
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
in

{
    home.activation.toolboxWidget = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="$HOME/.local/share/plasma/plasmoids/${widgetId}"
        run rm -rf "$dest"
        run mkdir -p "$HOME/.local/share/plasma/plasmoids"
        run cp -rL --no-preserve=mode ${plasmoid} "$dest"
        run chmod -R u+w "$dest"
    '';
}
