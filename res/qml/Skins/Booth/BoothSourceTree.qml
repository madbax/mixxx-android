import "../../Library" as LibraryComponent
import Mixxx 1.0 as Mixxx
import QtCore
import QtQuick
import "BoothColors"

// The library sources of the booth skin: the same sources as the shared
// library (Library/SourceTree.qml), with fewer columns and rows drawn like
// the track list of a player. infoTarget is the browser, which loads a
// track that is double tapped.
Mixxx.LibrarySourceTree {
    id: root

    // The BoothBrowse that shows these sources
    property var infoTarget: null

    // The columns of the track lists, chosen in BoothBrowse (☰ → COLUMNS),
    // like the columns of a player's browser. Their widths can be changed by
    // dragging the edge of their header; both are kept. A list shows changed
    // columns once it is opened again, as its columns are read then.
    readonly property var browseSettings: Settings {
        // Not a child: the children of a LibrarySourceTree are its sources
        property string visibleColumns: "artist,genre,bpm,key,added"
        // JSON: column name → width in pixels
        property string columnWidths: "{}"

        category: "BoothBrowse"
    }
    readonly property var columnWidthMap: {
        try {
            return JSON.parse(root.browseSettings.columnWidths);
        } catch (e) {
            return {};
        }
    }
    readonly property var shownColumnNames: root.browseSettings.visibleColumns.split(",").filter(name => name.length > 0)

    function columnWidth(name, defaultWidth) {
        const width = root.columnWidthMap[name];
        return width > 0 ? width : defaultWidth;
    }
    function isColumnShown(name) {
        return root.shownColumnNames.indexOf(name) >= 0;
    }
    function setColumnShown(name, shown) {
        const names = root.catalogColumns.map(column => column.name).filter(columnName => columnName === name ? shown : root.isColumnShown(columnName));
        root.browseSettings.visibleColumns = names.join(",");
    }
    // Called when the edge of a header was dragged (TrackList.columnResized)
    function setColumnWidthOf(columnIdx, role, width) {
        let name = "";
        if (role === Mixxx.TrackListColumn.Role.Title) {
            name = "title";
        } else {
            const column = root.catalogColumns.find(column => column.columnIdx === columnIdx);
            name = column ? column.name : "";
        }
        if (name.length === 0) {
            return;
        }
        const widths = Object.assign({}, root.columnWidthMap);
        widths[name] = Math.round(width);
        root.browseSettings.columnWidths = JSON.stringify(widths);
    }
    function resetColumnWidths() {
        root.browseSettings.columnWidths = "{}";
    }

    // A column of text that can be shown or hidden
    component TextColumn: Mixxx.TrackListColumn {
        id: textColumn

        property string name: ""
        property bool alignRight: false
        property bool dim: true
        property double defaultWidth: 100

        preferredWidth: root.columnWidth(textColumn.name, textColumn.defaultWidth)

        delegate: TextCell {
            alignRight: textColumn.alignRight
            dim: textColumn.dim
        }
    }

    // In the order they are shown
    readonly property list<Mixxx.TrackListColumn> catalogColumnList: [
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Artist
            defaultWidth: 160
            label: qsTr("ARTIST")
            name: "artist"
            role: Mixxx.TrackListColumn.Role.Artist
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Album
            defaultWidth: 150
            label: qsTr("ALBUM")
            name: "album"
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Genre
            defaultWidth: 130
            label: qsTr("GENRE")
            name: "genre"
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Comment
            defaultWidth: 170
            label: qsTr("COMMENT")
            name: "comment"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Bpm
            defaultWidth: 70
            dim: false
            label: "BPM"
            name: "bpm"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Key
            defaultWidth: 60
            dim: false
            label: qsTr("KEY")
            name: "key"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Duration
            defaultWidth: 70
            label: qsTr("TIME")
            name: "time"
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Rating
            defaultWidth: 70
            label: qsTr("RATING")
            name: "rating"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Year
            defaultWidth: 60
            label: qsTr("YEAR")
            name: "year"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.DateAdded
            defaultWidth: 100
            label: qsTr("ADDED")
            name: "added"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.TimesPlayed
            defaultWidth: 60
            label: qsTr("PLAYS")
            name: "plays"
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.AlbumArtist
            defaultWidth: 150
            label: qsTr("ALBUM ARTIST")
            name: "albumArtist"
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Composer
            defaultWidth: 150
            label: qsTr("COMPOSER")
            name: "composer"
        },
        TextColumn {
            alignRight: true
            columnIdx: Mixxx.TrackListColumn.SQLColumns.Bitrate
            defaultWidth: 80
            label: qsTr("BITRATE")
            name: "bitrate"
        },
        TextColumn {
            columnIdx: Mixxx.TrackListColumn.SQLColumns.FileType
            defaultWidth: 70
            label: qsTr("FILE")
            name: "fileType"
        }
    ]

    // catalogColumnList as a JavaScript array
    readonly property var catalogColumns: {
        const columns = [];
        for (let i = 0; i < root.catalogColumnList.length; ++i) {
            columns.push(root.catalogColumnList[i]);
        }
        return columns;
    }

    readonly property Mixxx.TrackListColumn positionColumn: Mixxx.TrackListColumn {
        columnIdx: Mixxx.TrackListColumn.SQLColumns.Position
        label: "#"
        preferredWidth: 40

        delegate: TextCell {
            alignRight: true
            dim: true
        }
    }

    // The default columns with the position after the cover
    function playlistColumns() {
        const columns = [];
        for (let i = 0; i < root.defaultColumns.length; ++i) {
            columns.push(root.defaultColumns[i]);
            if (i === 0) {
                columns.push(root.positionColumn);
            }
        }
        return columns;
    }

    readonly property Mixxx.TrackListColumn coverColumn: Mixxx.TrackListColumn {
        columnIdx: Mixxx.TrackListColumn.SQLColumns.Album
        preferredWidth: 40
        role: Mixxx.TrackListColumn.Role.Cover

        delegate: RowCell {
            id: coverCell

            Image {
                id: coverImage

                anchors.fill: parent
                anchors.margins: 3
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                source: cover_art
            }
            // A hairline, so covers don't melt into the row
            Rectangle {
                anchors.fill: coverImage
                border.color: BoothColors.imageOutline
                border.width: 1
                color: "transparent"
                visible: coverImage.status === Image.Ready
            }
        }
    }
    // Fills the room the other columns leave, unless its width was set
    readonly property Mixxx.TrackListColumn titleColumn: Mixxx.TrackListColumn {
        columnIdx: Mixxx.TrackListColumn.SQLColumns.Title
        fillSpan: 3
        label: qsTr("TRACK")
        preferredWidth: root.columnWidth("title", -1)
        role: Mixxx.TrackListColumn.Role.Title

        delegate: TextCell {
            dim: false
        }
    }

    // The columns shown. defaultColumns of LibrarySourceTree is constant, so
    // the sources bind to this property, which changes with the settings.
    readonly property var shownColumns: [root.coverColumn, root.titleColumn].concat(root.catalogColumns.filter(column => root.isColumnShown(column.name)))
    readonly property var shownPlaylistColumns: [root.coverColumn, root.positionColumn].concat(root.shownColumns.slice(1))

    defaultColumns: root.shownColumns

    Mixxx.LibraryAllTrackSource {
        columns: root.shownColumns
        label: qsTr("All...")
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownPlaylistColumns
        feature: Mixxx.LibraryFeatureSource.Feature.Playlists
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownColumns
        feature: Mixxx.LibraryFeatureSource.Feature.Crates
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownPlaylistColumns
        feature: Mixxx.LibraryFeatureSource.Feature.History
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownColumns
        feature: Mixxx.LibraryFeatureSource.Feature.Browse
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownPlaylistColumns
        feature: Mixxx.LibraryFeatureSource.Feature.Rekordbox
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownColumns
        feature: Mixxx.LibraryFeatureSource.Feature.EngineDJ
    }
    Mixxx.LibraryFeatureSource {
        columns: root.shownColumns
        feature: Mixxx.LibraryFeatureSource.Feature.Recordings
    }

    // A cell of a track row: dark rows, the selected one lit in blue. Tap
    // selects, double tap loads (see BoothBrowse.loadRow), long press opens
    // the track menu.
    component RowCell: Rectangle {
        id: rowCell

        readonly property var caps: capabilities

        // Played tracks (past the threshold of Mixxx.PlayedTracks) in green
        color: selected ? "#1e5fb4" : (played_mark ? (row % 2 === 0 ? BoothColors.playedRow : BoothColors.playedRowAlt) : (row % 2 === 0 ? BoothColors.sunken : BoothColors.surface2))
        implicitHeight: 44

        LibraryComponent.Track {
            anchors.fill: parent
            capabilities: rowCell.caps

            tap.onDoubleTapped: {
                tableView.selectionModel.selectRow(row);
                if (root.infoTarget) {
                    root.infoTarget.loadSelected(tableView);
                } else {
                    tableView.loadSelectedTrackIntoNextAvailableDeck(false);
                }
            }
            tap.onTapped: (eventPoint, button) => {
                tableView.selectionModel.selectRow(row);
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            color: BoothColors.background
            height: 1
        }
    }
    component TextCell: RowCell {
        id: textCell

        property bool alignRight: false
        property bool dim: false

        Text {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            color: selected ? BoothColors.onSelected : (textCell.dim ? BoothColors.textDim : BoothColors.textBright)
            elide: Text.ElideRight
            font.pixelSize: 15
            horizontalAlignment: textCell.alignRight ? Text.AlignRight : Text.AlignLeft
            text: display ?? ""
            verticalAlignment: Text.AlignVCenter
        }
    }
}
