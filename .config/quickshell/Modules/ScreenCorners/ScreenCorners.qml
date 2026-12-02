pragma ComponentBehavior: Bound
import qs.Services
import qs.Modules.Common
import qs.Modules.Common.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: screenCorners
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: cornerWindow
            visible: !GlobalStates.gameMode
                && (ConfigOptions.appearance.fakeScreenRounding === 1
                    || (ConfigOptions.appearance.fakeScreenRounding === 2
                        && !screenCorners.activeWindow?.fullscreen))

            required property var modelData

            screen: modelData
            exclusionMode: ExclusionMode.Ignore
            mask: Region {
                item: null
            }
            // The public Hyprland import re-exports this attached type, which qmllint cannot resolve.
            HyprlandWindow.visibleMask: cornerWindow.visibleCorners // qmllint disable unqualified
            readonly property Region visibleCorners: Region {
                Region {
                    item: topLeftCorner
                }
                Region {
                    item: topRightCorner
                }
                Region {
                    item: bottomLeftCorner
                }
                Region {
                    item: bottomRightCorner
                }
            }
            WlrLayershell.namespace: "quickshell:screenCorners"
            WlrLayershell.layer: WlrLayer.Overlay
            color: "transparent"

            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }

            RoundCorner {
                id: topLeftCorner
                anchors.top: parent.top
                anchors.left: parent.left
                size: Appearance.rounding.screenRounding
                corner: cornerEnum.topLeft
            }
            RoundCorner {
                id: topRightCorner
                anchors.top: parent.top
                anchors.right: parent.right
                size: Appearance.rounding.screenRounding
                corner: cornerEnum.topRight
            }
            RoundCorner {
                id: bottomLeftCorner
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                size: Appearance.rounding.screenRounding
                corner: cornerEnum.bottomLeft
            }
            RoundCorner {
                id: bottomRightCorner
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                size: Appearance.rounding.screenRounding
                corner: cornerEnum.bottomRight
            }

        }

    }

}
