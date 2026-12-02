pragma ComponentBehavior: Bound

import qs.Services
import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Modules.Common.Functions
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

DockButton {
    id: root
    property var appToplevel
    property var appListRoot
    property int lastFocused: -1
    property real iconSize: 35
    property real countDotWidth: 10
    property real countDotHeight: 4
    property bool appIsActive: appToplevel.toplevels.find(t => (t.activated == true)) !== undefined
    readonly property int activeToplevelIndex: {
        const index = appToplevel.toplevels.findIndex(t => t.activated)
        return index < 0 ? -1 : Math.min(index, 2) // Clamp to the last visible dot
    }

    property bool isSeparator: appToplevel.appId === "SEPARATOR"
    property var desktopEntry: DesktopEntries.byId(appToplevel.appId)
    enabled: !isSeparator
    implicitWidth: isSeparator ? 1 : implicitHeight - topInset - bottomInset

    Loader {
        active: root.isSeparator
        anchors {
            fill: parent
            topMargin: Appearance.sizes.hyprlandGapsOut + root.dockPadding + Appearance.rounding.normal
            bottomMargin: Appearance.sizes.hyprlandGapsOut + root.dockPadding + Appearance.rounding.normal
        }
        sourceComponent: DockSeparator {
            dockPadding: root.dockPadding
        }
    }

    Loader {
        anchors.fill: parent
        active: root.appToplevel.toplevels.length > 0
        sourceComponent: MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: {
                root.appListRoot.lastHoveredButton = root
                root.appListRoot.buttonHovered = true
                root.lastFocused = root.appToplevel.toplevels.length - 1
            }
            onExited: {
                if (root.appListRoot.lastHoveredButton === root) {
                    root.appListRoot.buttonHovered = false
                }
            }
        }
    }

    onClicked: {
        if (appToplevel.toplevels.length === 0) {
            AppLauncher.launchDesktopEntry(root.desktopEntry);
            return;
        }
        lastFocused = (lastFocused + 1) % appToplevel.toplevels.length
        AppLauncher.activateToplevel(appToplevel.toplevels[lastFocused])
    }

    middleClickAction: () => {
        AppLauncher.launchDesktopEntry(root.desktopEntry);
    }

    contentItem: Loader {
        active: !root.isSeparator
        sourceComponent: Item {
            anchors.centerIn: parent

            Loader {
                id: iconImageLoader
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                active: !root.isSeparator
                sourceComponent: IconImage {
                    source: Quickshell.iconPath(AppSearch.guessIcon(root.appToplevel.appId), "image-missing")
                    implicitSize: root.iconSize
                }
            }

            RowLayout {
                spacing: 3
                anchors {
                    top: iconImageLoader.bottom
                    topMargin: 2
                    horizontalCenter: parent.horizontalCenter
                }
                Repeater {
                    model: Math.min(root.appToplevel.toplevels.length, 3)
                    delegate: Rectangle {
                        required property int index
                        radius: Appearance.rounding.full
                        implicitWidth: (root.appToplevel.toplevels.length <= 3) ?
                            root.countDotWidth : root.countDotHeight // Circles when too many
                        implicitHeight: root.countDotHeight
                        color: index === root.activeToplevelIndex ? Appearance.colors.colPrimary : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.7)
                    }
                }
            }
        }
    }
}
