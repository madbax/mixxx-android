import QtQuick
import "../Theme"

Rectangle {
    id: root

    Drag.dragType: Drag.None
    anchors.fill: parent
    // Played tracks (past the threshold of Mixxx.PlayedTracks) in green
    color: selected ? Theme.accentColor : (played_mark ? (row % 2 == 0 ? "#0f2a16" : "#13331b") : (row % 2 == 0 ? Theme.sunkenBackgroundColor : Theme.backgroundColor))

    Rectangle {
        id: border

        color: Theme.darkGray2
        width: 1

        anchors {
            bottom: parent.bottom
            right: parent.right
            top: parent.top
        }
    }
}
