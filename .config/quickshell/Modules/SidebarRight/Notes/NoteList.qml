pragma ComponentBehavior: Bound

import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Services
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    property int noteSpacing: 5
    property int notePadding: 8
    property int listBottomPadding: 80
    property string selectedFilePath: ""
    readonly property bool canGenerate: selectedFilePath !== "" && Notes.model.count > 0
        && Notes.model.indexOf(`file://${selectedFilePath}`) >= 0

    function generateSelected() {
        if (canGenerate)
            Notes.regenerate(selectedFilePath)
    }

    Flickable {
        id: flickable
        anchors.fill: parent
        contentHeight: columnLayout.height

        clip: true
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: flickable.width
                height: flickable.height
                radius: Appearance.rounding.small
            }
        }

        ColumnLayout {
            id: columnLayout
            width: parent.width
            spacing: 0
            Repeater {
                model: Notes.model
                delegate: Item {
                    id: noteItem
                    required property string filePath
                    required property date fileModified
                    readonly property string sourceText: noteFile.text()
                    readonly property var note: Notes.parse(sourceText)
                    property bool expanded: false
                    property bool deleting: false

                    Layout.fillWidth: true
                    implicitHeight: noteRectangle.implicitHeight + root.noteSpacing
                    height: implicitHeight
                    clip: true

                    Behavior on implicitHeight {
                        enabled: noteItem.deleting
                        NumberAnimation {
                            duration: Appearance.animation.elementMoveFast.duration
                            easing.type: Appearance.animation.elementMoveFast.type
                            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                        }
                    }

                    function startDelete() {
                        if (root.selectedFilePath === filePath)
                            root.selectedFilePath = ""
                        deleting = true
                        noteItem.implicitHeight = 0
                        deleteTimer.start()
                    }

                    FileView {
                        id: noteFile
                        path: noteItem.filePath
                        blockLoading: true // no height jump while the list rebuilds
                        watchChanges: true
                        onFileChanged: reload()
                    }

                    Timer {
                        id: deleteTimer
                        interval: Appearance.animation.elementMoveFast.duration
                        repeat: false
                        onTriggered: {
                            noteFile.watchChanges = false // skip reloading the deleted file
                            Notes.remove(noteItem.filePath)
                        }
                    }

                    Rectangle {
                        id: noteRectangle
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        implicitHeight: noteContentLayout.implicitHeight
                        color: Appearance.colors.colLayer2
                        radius: Appearance.rounding.small
                        border.width: root.selectedFilePath === noteItem.filePath ? 1 : 0
                        border.color: Appearance.colors.colPrimary

                        TapHandler {
                            enabled: !noteItem.deleting
                            onTapped: root.selectedFilePath = noteItem.filePath
                        }

                        ColumnLayout {
                            id: noteContentLayout
                            anchors.left: parent.left
                            anchors.right: parent.right

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: root.notePadding
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 10
                                    Layout.rightMargin: 4
                                    text: noteItem.note.title
                                    textFormat: Text.PlainText
                                    font.bold: true
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                                NoteActionButton {
                                    Layout.rightMargin: 8
                                    tooltipText: noteItem.expanded ? qsTr("Collapse note") : qsTr("Expand note")
                                    Accessible.name: tooltipText
                                    onClicked: noteItem.expanded = !noteItem.expanded

                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        horizontalAlignment: Text.AlignHCenter
                                        text: noteItem.expanded ? "expand_less" : "expand_more"
                                        iconSize: Appearance.font.pixelSize.larger
                                    }
                                }
                            }
                            StyledText {
                                visible: noteItem.expanded
                                Layout.fillWidth: true
                                Layout.leftMargin: 10
                                Layout.rightMargin: 10
                                text: noteItem.note.body
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                            }
                            RowLayout {
                                Layout.leftMargin: 10
                                Layout.rightMargin: 10
                                Layout.bottomMargin: root.notePadding
                                Item {
                                    Layout.fillWidth: true
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.small - 2
                                    color: Appearance.m3colors.m3outline
                                    opacity: 0.5
                                    text: Qt.formatDateTime(noteItem.note.createdAt ?? noteItem.fileModified, "d MMM yyyy, hh:mm")
                                }
                                RowLayout {
                                    spacing: 0
                                    NoteActionButton {
                                        Layout.fillWidth: false
                                        tooltipText: qsTr("Copy")
                                        onClicked: Quickshell.clipboardText = noteItem.note.body
                                        contentItem: MaterialSymbol {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "content_copy"
                                            iconSize: Appearance.font.pixelSize.larger
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                    NoteActionButton {
                                        Layout.fillWidth: false
                                        tooltipText: qsTr("Open note in default app")
                                        Accessible.name: tooltipText
                                        onClicked: Quickshell.execDetached(["xdg-open", noteItem.filePath])
                                        contentItem: MaterialSymbol {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "open_in_new"
                                            iconSize: Appearance.font.pixelSize.larger
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                    NoteActionButton {
                                        Layout.fillWidth: false
                                        tooltipText: qsTr("Delete")
                                        onClicked: noteItem.startDelete()
                                        contentItem: MaterialSymbol {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "delete_forever"
                                            iconSize: Appearance.font.pixelSize.larger
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

            }
            // Bottom padding
            Item {
                implicitHeight: root.listBottomPadding
            }
        }
    }

    Item { // Placeholder when list is empty
        visible: opacity > 0
        opacity: Notes.model.count === 0 ? 1 : 0
        anchors.fill: parent

        Behavior on opacity {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: 55
                color: Appearance.m3colors.m3outline
                text: "note"
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3outline
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("No notes yet")
            }
        }
    }
}
