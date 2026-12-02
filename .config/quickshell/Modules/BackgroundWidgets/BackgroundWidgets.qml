pragma ComponentBehavior: Bound

import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Services
import qs.Modules.Common.Functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland as HyprlandApi
import Quickshell.Services.UPower

Scope {
    id: root
    property string filePath: `${Directories.state}/user/generated/wallpaper/least_busy_region.json`
    property real defaultX: (ConfigOptions?.background.clockX ?? -500)
    property real defaultY: (ConfigOptions?.background.clockY ?? -500)
    property real centerX: defaultX
    property real centerY: defaultY
    property real effectiveCenterX: ConfigOptions?.background.fixedClockPosition ? defaultX : centerX
    property real effectiveCenterY: ConfigOptions?.background.fixedClockPosition ? defaultY : centerY
    property color dominantColor: Appearance.colors.colPrimary
    property bool dominantColorIsDark: dominantColor.hslLightness < 0.5
    property color colBackground: ColorUtils.transparentize(ColorUtils.mix(Appearance.colors.colPrimary, Appearance.colors.colSecondaryContainer), 1)
    property color colText: ColorUtils.colorWithLightness(Appearance.colors.colPrimary, (root.dominantColorIsDark ? 0.8 : 0.12))

    function updateWidgetPosition(fileContent) {
        // console.log("[BackgroundWidgets] Updating widget position with content:", fileContent)
        const parsedContent = JSON.parse(fileContent)
        root.centerX = parsedContent.center_x
        root.centerY = parsedContent.center_y
        root.dominantColor = parsedContent.dominant_color || Appearance.colors.colPrimary
    }

    Timer {
        id: delayedFileRead
        interval: ConfigOptions.hacks.arbitraryRaceConditionDelay
        running: false
        onTriggered: {
            root.updateWidgetPosition(leastBusyRegionFileView.text())
        }
    }

    FileView {
        id: leastBusyRegionFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: !ConfigOptions?.background.fixedClockPosition
        onFileChanged: {
            this.reload()
            delayedFileRead.start()
        }
        onLoadedChanged: {
            const fileContent = leastBusyRegionFileView.text()
            root.updateWidgetPosition(fileContent)
        }
    }

    Variants { // For each monitor
        model: Quickshell.screens

        PanelWindow { // Window
            id: windowRoot
            required property var modelData
            readonly property HyprlandApi.HyprlandMonitor monitor: HyprlandApi.Hyprland.monitorFor(modelData)
            // Windows already cover the bottom layer, so only a fullscreen client on this screen needs hiding
            readonly property bool coveredByFullscreen: HyprlandData.windowList.some(window =>
                window.fullscreen > 0
                && window.monitor === windowRoot.monitor?.id
                && window.workspace?.id === windowRoot.monitor?.activeWorkspace?.id)
            screen: modelData
            visible: !(windowRoot.coveredByFullscreen && ConfigOptions.background.hideWhenFullscreen)
            property var textHorizontalAlignment: root.effectiveCenterX / monitor.scale < windowRoot.width / 3 ? Text.AlignLeft :
                (root.effectiveCenterX / monitor.scale > windowRoot.width * 2 / 3 ? Text.AlignRight : Text.AlignHCenter)

            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "quickshell:backgroundWidgets"
            // The widget position is measured in full screen coordinates, so the bar must not shift the surface
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom:true
                left: true
                right: true
            }
            color: "transparent"
            readonly property Region widgetMask: Region {
                item: widgetBackground
            }
            // The linter misses the HyprlandWindow re-export in Quickshell's type metadata.
            HyprlandApi.HyprlandWindow.visibleMask: windowRoot.widgetMask // qmllint disable unqualified

            Rectangle {
                id: widgetBackground
                property real verticalPadding: 20
                property real horizontalPadding: 30
                radius: 40
                color: root.colBackground
                implicitHeight: columnLayout.implicitHeight + verticalPadding * 2
                implicitWidth: columnLayout.implicitWidth + horizontalPadding * 2
                anchors {
                    left: parent.left
                    top: parent.top
                    leftMargin: (root.effectiveCenterX / windowRoot.monitor.scale - implicitWidth / 2)
                    topMargin: (root.effectiveCenterY / windowRoot.monitor.scale - implicitHeight / 2)
                    Behavior on leftMargin {
                        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                    }
                    Behavior on topMargin {
                        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                    }
                }

                ColumnLayout {
                    id: columnLayout
                    anchors.centerIn: parent
                    spacing: -5

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: windowRoot.textHorizontalAlignment
                        font.pixelSize: 95
                        color: root.colText
                        style: Text.Raised
                        styleColor: Appearance.colors.colShadow
                        text: DateTime.time
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: windowRoot.textHorizontalAlignment
                        font.pixelSize: 25
                        color: root.colText
                        style: Text.Raised
                        styleColor: Appearance.colors.colShadow
                        text: DateTime.date
                    }
                }
            }
        }

    }

}
