pragma ComponentBehavior: Bound

import qs.Services
import qs.Modules.Common
import qs.Modules.Common.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland as HyprlandApi

Scope { // Scope
    id: root
    readonly property bool pinned: ConfigOptions?.dock.pinnedOnStartup ?? false

    HyprlandApi.GlobalShortcut {
        name: "dockToggle"
        description: qsTr("Toggles automatic dock hiding")

        onPressed: {
            const automaticallyHide = root.pinned;
            ConfigLoader.setConfigValueAndSave("dock.pinnedOnStartup", !automaticallyHide);
            ConfigLoader.setConfigValueAndSave("dock.hoverToReveal", automaticallyHide);
        }
    }

    Variants { // For each monitor
        model: Quickshell.screens

        PanelWindow { // Window
            id: dockRoot
            required property var modelData
            screen: modelData

            property bool reveal: root.pinned
                || (ConfigOptions?.dock.hoverToReveal && dockMouseArea.containsMouse)
                || dockApps.requestDockShow
                || (!ToplevelManager.activeToplevel?.activated)

            anchors {
                bottom: true
                left: true
                right: true
            }

            exclusiveZone: root.pinned ? implicitHeight
                - (Appearance.sizes.hyprlandGapsOut)
                - (Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut) : 0

            implicitWidth: dockBackground.implicitWidth
            WlrLayershell.namespace: "quickshell:dock"
            color: "transparent"

            implicitHeight: (ConfigOptions?.dock.height ?? 70) + Appearance.sizes.elevationMargin + Appearance.sizes.hyprlandGapsOut

            mask: Region {
                item: dockMouseArea
            }

            MouseArea {
                id: dockMouseArea
                anchors.top: parent.top
                height: parent.height
                anchors.topMargin: dockRoot.reveal ? 0 :
                    ConfigOptions?.dock.hoverToReveal ? (dockRoot.implicitHeight - ConfigOptions.dock.hoverRegionHeight) :
                    (dockRoot.implicitHeight + 1)

                anchors.left: parent.left
                anchors.right: parent.right
                hoverEnabled: true

                Behavior on anchors.topMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                Item {
                    id: dockHoverRegion
                    anchors.fill: parent

                    Item { // Wrapper for the dock background
                        id: dockBackground
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            horizontalCenter: parent.horizontalCenter
                        }

                        implicitWidth: dockRow.implicitWidth + 5 * 2
                        height: parent.height - Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut

                        StyledRectangularShadow {
                            target: dockVisualBackground
                        }
                        Rectangle { // The real rectangle that is visible
                            id: dockVisualBackground
                            property real margin: Appearance.sizes.elevationMargin
                            anchors.fill: parent
                            anchors.topMargin: Appearance.sizes.elevationMargin
                            anchors.bottomMargin: Appearance.sizes.hyprlandGapsOut
                            color: Appearance.colors.colLayer0
                            radius: Appearance.rounding.large
                        }

                        RowLayout {
                            id: dockRow
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 3
                            property real padding: 5

                            DockApps {
                                id: dockApps
                                dockPadding: dockRow.padding
                            }
                            DockSeparator {
                                dockPadding: dockRow.padding
                            }
                            DockButton {
                                dockPadding: dockRow.padding
                                Layout.fillHeight: true
                                onClicked: HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:overviewToggle]])")
                                contentItem: MaterialSymbol {
                                    anchors.fill: parent
                                    horizontalAlignment: Text.AlignHCenter
                                    font.pixelSize: parent.width / 2
                                    text: "apps"
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }
                    }
                }

            }
        }
    }
}
