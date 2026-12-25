import QtQuick

// Matrix digital rain for the SDDM login screen.
// Columns of random characters fall at their own speed, each with a bright head and a
// fading tail. Only QtQuick is needed, so it works in the greeter without extra packages.
// The motion is plain property animation on whole columns, so the cost per frame is small.
Item {
    id: root

    // Size of one character cell, in logical pixels (the greeter scale is applied on top)
    property int cell: 14

    // Characters in each trail, head included
    property int trail: 24

    // Fall speed range, in logical pixels per second
    property real minSpeed: 90
    property real maxSpeed: 260

    // Longest rest between two falls of the same column, in milliseconds
    property int maxPause: 2500

    // Share of the columns that rain, from 0 to 1. Lower is sparser (and cheaper to draw).
    property real density: 1.0

    // How often characters change, in milliseconds. Lower is busier.
    property int flickerInterval: 80

    // Digits and Latin letters only, so no font fallback is needed in the greeter
    property string glyphs: "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ=+-*/<>:;.|"
    property string fontFamily: "monospace"

    // The first character of each trail is this color. The rest use tailColor, fading out.
    property color headColor: "#d8ffd8"
    property color tailColor: "#00ff00"

    clip: true

    function randomGlyph() {
        return glyphs.charAt(Math.floor(Math.random() * glyphs.length))
    }

    Repeater {
        id: columns

        model: Math.floor(root.width / root.cell)

        delegate: Item {
            id: column

            required property int index

            property real speed: root.minSpeed

            // Decided once per column, so a sparse layer keeps the same columns
            readonly property bool active: Math.random() < root.density

            // 0 means the trail is just above the top edge, 1 just below the bottom edge
            property real pos: 0
            property bool primed: false

            readonly property real travel: root.height + height

            // Center the grid of columns, so the left and right margins match
            x: index * root.cell + Math.round((root.width - columns.count * root.cell) / 2)
            y: -height + pos * travel
            width: root.cell
            height: root.trail * root.cell

            // Pick a new speed and new characters, then start one fall
            function start() {
                if (!active) {
                    return
                }
                speed = root.minSpeed + Math.random() * (root.maxSpeed - root.minSpeed)
                for (var i = 0; i < glyphRepeater.count; ++i) {
                    glyphRepeater.itemAt(i).text = root.randomGlyph()
                }

                // The first fall starts part way down, so the screen is not empty at first
                var from = primed ? 0 : Math.random()
                primed = true

                fall.from = from
                fall.duration = Math.max(1, Math.round(travel / speed * 1000 * (1 - from)))
                fall.restart()
            }

            function mutate() {
                var last = glyphRepeater.count - 1
                if (last < 0) {
                    return
                }
                glyphRepeater.itemAt(last).text = root.randomGlyph()
                glyphRepeater.itemAt(Math.floor(Math.random() * last)).text = root.randomGlyph()
            }

            NumberAnimation {
                id: fall

                target: column
                property: "pos"
                to: 1

                // Rest for a random time, then fall again
                onFinished: {
                    rest.interval = Math.max(1, Math.floor(Math.random() * root.maxPause))
                    rest.restart()
                }
            }

            Timer {
                id: rest

                onTriggered: column.start()
            }

            Component.onCompleted: start()

            Repeater {
                id: glyphRepeater

                model: column.active ? root.trail : 0

                delegate: Text {
                    required property int index

                    // 0 at the top of the trail, 1 at the head
                    readonly property real fade: index / Math.max(1, root.trail - 1)

                    y: index * root.cell
                    width: root.cell
                    height: root.cell
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    textFormat: Text.PlainText
                    font.family: root.fontFamily
                    font.pixelSize: root.cell - 2
                    text: root.randomGlyph()
                    color: index === root.trail - 1
                        ? root.headColor
                        : Qt.rgba(root.tailColor.r, root.tailColor.g, root.tailColor.b,
                                  0.9 * Math.pow(fade, 1.5))
                }
            }
        }
    }

    // Change a few characters at random on every tick
    Timer {
        interval: root.flickerInterval
        running: root.visible
        repeat: true
        onTriggered: {
            var count = Math.ceil(columns.count / 3)
            for (var i = 0; i < count; ++i) {
                var column = columns.itemAt(Math.floor(Math.random() * columns.count))
                if (column) {
                    column.mutate()
                }
            }
        }
    }
}
