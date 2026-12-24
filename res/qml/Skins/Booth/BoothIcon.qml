import QtQuick
import QtQuick.Shapes
import "BoothColors"

// The line icons of the booth skin, drawn with Shape on a 24×24 grid.
// Android's fonts lack many symbols (☰, ⇅) or draw them as emoji, which
// look different on every phone; drawn icons look the same everywhere and
// take their color from the state of their control.
Item {
    id: root

    // close, chevronRight, arrowUp, arrowDown, menu, cycle, info
    required property string name
    property color color: BoothColors.text
    // Stroke on the 24 grid: 2 matches bold text
    property real stroke: 2

    readonly property var paths: ({
            "close": "M 6 6 L 18 18 M 18 6 L 6 18",
            "chevronRight": "M 9 5 L 16 12 L 9 19",
            "chevronLeft": "M 15 5 L 8 12 L 15 19",
            "arrowLeft": "M 19 12 L 5 12 M 11 6 L 5 12 L 11 18",
            "arrowUp": "M 12 19 L 12 5 M 6 11 L 12 5 L 18 11",
            "arrowDown": "M 12 5 L 12 19 M 6 13 L 12 19 L 18 13",
            "menu": "M 4 7 L 20 7 M 4 12 L 20 12 M 4 17 L 20 17",
            "cycle": "M 8 20 L 8 4 M 4 8 L 8 4 L 12 8 M 16 4 L 16 20 M 12 16 L 16 20 L 20 16",
            "info": "M 12 11 L 12 17 M 12 7 L 12 7.5"
        })

    implicitHeight: 16
    implicitWidth: 16

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(root.width / 24, root.height / 24)
            strokeColor: root.color
            strokeWidth: root.stroke * Math.min(root.width, root.height) / 24

            PathSvg {
                path: root.paths[root.name] ?? ""
            }
        }
    }
}
