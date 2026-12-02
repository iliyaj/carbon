import qs.Modules.Common
import qs.Modules.Common.Widgets
import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import Quickshell.Hyprland as HyprlandApi

Item {
    id: root
    required property var bar
    readonly property HyprlandApi.HyprlandMonitor monitor: HyprlandApi.Hyprland.monitorFor(root.bar.screen)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel

    implicitWidth: colLayout.implicitWidth

    ColumnLayout {
        id: colLayout

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: -4

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            elide: Text.ElideRight
            text: root.activeWindow?.activated ? root.activeWindow?.appId : qsTr("Desktop")
        }

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer0
            elide: Text.ElideRight
            text: root.activeWindow?.activated ? root.activeWindow?.title : `${qsTr("Workspace")} ${root.monitor.activeWorkspace?.id}`
        }

    }

}
