pragma ComponentBehavior: Bound

import qs.Services
import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Modules.Common.Functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland as HyprlandApi
import Quickshell.Services.UPower

Scope {
    id: bar

    readonly property int barHeight: Appearance.sizes.barHeight
    readonly property int sidebarButtonIconSize: Appearance.font.pixelSize.huge
    // Fixed so both sidebar buttons match, since their glyphs have different advance widths
    readonly property int sidebarButtonWidth: sidebarButtonIconSize + 10 * 2
    property bool showBarBackground: ConfigOptions.bar.showBackground

    component VerticalBarSeparator: Rectangle {
        Layout.topMargin: bar.barHeight / 3
        Layout.bottomMargin: bar.barHeight / 3
        Layout.fillHeight: true
        implicitWidth: 1
        color: Appearance.colors.colOutlineVariant
    }

    Variants { // For each monitor
        model: {
            const screens = Quickshell.screens;
            const list = ConfigOptions.bar.screenList;
            if (!list || list.length === 0)
                return screens;
            return screens.filter(screen => list.includes(screen.name));
        }

        PanelWindow { // Bar window
            id: barRoot
            screen: modelData

            required property ShellScreen modelData
            property real useShortenedForm: (Appearance.sizes.barHellaShortenScreenWidthThreshold >= screen.width) ? 2 :
                (Appearance.sizes.barShortenScreenWidthThreshold >= screen.width) ? 1 : 0
            readonly property int configuredCenterSideModuleWidth:
                (useShortenedForm == 2) ? Appearance.sizes.barCenterSideModuleWidthHellaShortened :
                (useShortenedForm == 1) ? Appearance.sizes.barCenterSideModuleWidthShortened :
                    Appearance.sizes.barCenterSideModuleWidth
            readonly property int requiredCenterSideModuleWidth: Math.max(configuredCenterSideModuleWidth,
                Math.ceil(rightCenterGroupContent.implicitWidth))
            readonly property bool utilityButtonsVisible: ConfigOptions.bar.verbose && useShortenedForm === 0 && (
                ConfigOptions.bar.utilButtons.showScreenSnip
                || ConfigOptions.bar.utilButtons.showScreenSnipDelayed
                || ConfigOptions.bar.utilButtons.showColorPicker
                || ConfigOptions.bar.utilButtons.showClipboard
                || ConfigOptions.bar.utilButtons.showFileManager
                || ConfigOptions.bar.utilButtons.showMicToggle
                || ConfigOptions.bar.utilButtons.showKeyboardToggle
                || ConfigOptions.bar.utilButtons.showDarkModeToggle
            )
            readonly property bool batteryVisible: ConfigOptions.bar.modules.showBattery
                && useShortenedForm < 2 && UPower.displayDevice.isLaptopBattery
            readonly property bool rightCenterVisible: ConfigOptions.bar.showClock
                || utilityButtonsVisible || batteryVisible
            property int centerSideModuleWidth: configuredCenterSideModuleWidth

            // A button may expand the paired modules, but hiding one must not resize the media title
            onRequiredCenterSideModuleWidthChanged: centerSideModuleWidth = Math.max(centerSideModuleWidth,
                requiredCenterSideModuleWidth)
            onConfiguredCenterSideModuleWidthChanged: Qt.callLater(resetCenterSideModuleWidth)
            Component.onCompleted: resetCenterSideModuleWidth()

            function resetCenterSideModuleWidth() {
                centerSideModuleWidth = requiredCenterSideModuleWidth
            }

            WlrLayershell.namespace: "quickshell:bar"
            // Constant across game mode; resizing the layer makes Hyprland replay the bar's slide
            implicitHeight: bar.barHeight + Appearance.rounding.screenRounding
            exclusiveZone: bar.showBarBackground ? bar.barHeight : (bar.barHeight - 4)
            mask: Region {
                item: barContent
            }
            color: "transparent"

            anchors {
                top: !ConfigOptions.bar.bottom
                bottom: ConfigOptions.bar.bottom
                left: true
                right: true
            }

            Rectangle { // Bar background
                id: barContent
                anchors {
                    right: parent.right
                    left: parent.left
                    top: !ConfigOptions.bar.bottom ? parent.top : undefined
                    bottom: ConfigOptions.bar.bottom ? parent.bottom : undefined
                }
                color: bar.showBarBackground ? Appearance.colors.colLayer0 : "transparent"
                height: bar.barHeight

                MouseArea { // Left side
                    id: barLeftSideMouseArea
                    anchors.left: parent.left
                    implicitHeight: bar.barHeight
                    width: (barRoot.width - middleSection.width) / 2
                    property bool hovered: false
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    propagateComposedEvents: true
                    onEntered: (event) => {
                        barLeftSideMouseArea.hovered = true
                    }
                    onExited: (event) => {
                        barLeftSideMouseArea.hovered = false
                    }
                    Item {  // Left section
                        anchors.fill: parent
                        implicitHeight: leftSectionRowLayout.implicitHeight
                        implicitWidth: leftSectionRowLayout.implicitWidth

                        RowLayout { // Content
                            id: leftSectionRowLayout
                            anchors.fill: parent
                            spacing: 10

                            RippleButton { // Left sidebar button
                                id: leftSidebarButton
                                visible: ConfigOptions.bar.modules.showLeftSidebarButton
                                Layout.margins: 4
                                Layout.leftMargin: Appearance.spacing.xs
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                                implicitWidth: bar.sidebarButtonWidth
                                buttonRadius: Appearance.rounding.full
                                colBackground: barLeftSideMouseArea.hovered ? Appearance.colors.colLayer1Hover : ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                                colBackgroundHover: Appearance.colors.colLayer1Hover
                                colRipple: Appearance.colors.colLayer1Active
                                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                                colRippleToggled: Appearance.colors.colSecondaryContainerActive
                                toggled: GlobalStates.sidebarLeftOpen
                                property color colText: toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0

                                Behavior on colText {
                                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                                }

                                onPressed: {
                                    HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:sidebarLeftToggle]])")
                                }

                                MaterialSymbol {
                                    id: leftSidebarIcon
                                    anchors.centerIn: parent
                                    text: "apps"
                                    iconSize: bar.sidebarButtonIconSize
                                    color: leftSidebarButton.colText
                                }
                            }

                            ActiveWindow {
                                visible: ConfigOptions.bar.modules.showActiveWindow
                                    && barRoot.useShortenedForm === 0
                                Layout.leftMargin: leftSidebarButton.visible ? 0 : Appearance.spacing.xs
                                Layout.rightMargin: Appearance.rounding.screenRounding
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                bar: barRoot
                            }
                        }
                    }
                }

                RowLayout { // Middle section
                    id: middleSection
                    anchors.centerIn: parent
                    spacing: ConfigOptions?.bar.borderless ? 4 : 8

                    BarGroup {
                        id: leftCenterGroup
                        visible: ConfigOptions.bar.modules.showResources || mediaWidget.visible
                        Layout.preferredWidth: mediaWidget.visible ? barRoot.centerSideModuleWidth : -1
                        Layout.fillHeight: true

                        Resources {
                            visible: ConfigOptions.bar.modules.showResources
                            Layout.fillWidth: barRoot.useShortenedForm === 2
                        }

                        Media {
                            id: mediaWidget
                            visible: ConfigOptions.bar.modules.showMedia && barRoot.useShortenedForm < 2
                            Layout.fillWidth: true
                        }

                    }

                    VerticalBarSeparator {
                        visible: ConfigOptions?.bar.borderless && leftCenterGroup.visible
                            && (middleCenterGroup.visible || rightCenterGroup.visible)
                    }

                    BarGroup {
                        id: middleCenterGroup
                        visible: ConfigOptions.bar.modules.showWorkspaces
                        padding: workspacesWidget.widgetPadding
                        Layout.fillHeight: true

                        Workspaces {
                            id: workspacesWidget
                            bar: barRoot
                            Layout.fillHeight: true
                            MouseArea { // Right-click to toggle overview
                                anchors.fill: parent
                                acceptedButtons: Qt.RightButton

                                onPressed: (event) => {
                                    if (event.button === Qt.RightButton) {
                                        HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:overviewToggle]])")
                                    }
                                }
                            }
                        }
                    }

                    VerticalBarSeparator {
                        visible: ConfigOptions?.bar.borderless && middleCenterGroup.visible
                            && rightCenterGroup.visible
                    }

                    MouseArea {
                        id: rightCenterGroup
                        visible: barRoot.rightCenterVisible
                        implicitWidth: rightCenterGroupContent.implicitWidth
                        implicitHeight: rightCenterGroupContent.implicitHeight
                        Layout.preferredWidth: ConfigOptions.bar.showClock ? barRoot.centerSideModuleWidth : -1
                        Layout.fillHeight: true

                        onPressed: {
                            HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:sidebarRightToggle]])")
                        }

                        BarGroup {
                            id: rightCenterGroupContent
                            anchors.fill: parent

                            ClockWidget {
                                visible: ConfigOptions.bar.showClock
                                showDate: (ConfigOptions.bar.verbose && barRoot.useShortenedForm < 2)
                                Layout.alignment: Qt.AlignVCenter
                                Layout.fillWidth: true
                            }

                            UtilButtons {
                                visible: barRoot.utilityButtonsVisible
                                Layout.alignment: Qt.AlignVCenter
                            }

                            BatteryIndicator {
                                visible: barRoot.batteryVisible
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }

                }

                MouseArea { // Right side
                    id: barRightSideMouseArea

                    anchors.right: parent.right
                    implicitHeight: bar.barHeight
                    width: (barRoot.width - middleSection.width) / 2

                    property bool hovered: false

                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    propagateComposedEvents: true
                    onEntered: (event) => {
                        barRightSideMouseArea.hovered = true
                    }
                    onExited: (event) => {
                        barRightSideMouseArea.hovered = false
                    }

                    Item {
                        anchors.fill: parent
                        implicitHeight: rightSectionRowLayout.implicitHeight
                        implicitWidth: rightSectionRowLayout.implicitWidth

                        RowLayout {
                            id: rightSectionRowLayout
                            anchors.fill: parent
                            spacing: 5
                            layoutDirection: Qt.RightToLeft

                            RippleButton { // Right sidebar button
                                id: rightSidebarButton
                                visible: ConfigOptions.bar.modules.showRightSidebarButton
                                Layout.margins: 4
                                Layout.rightMargin: Appearance.spacing.xs
                                Layout.fillHeight: true
                                implicitWidth: bar.sidebarButtonWidth
                                buttonRadius: Appearance.rounding.full
                                colBackground: barRightSideMouseArea.hovered ? Appearance.colors.colLayer1Hover : ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                                colBackgroundHover: Appearance.colors.colLayer1Hover
                                colRipple: Appearance.colors.colLayer1Active
                                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                                colRippleToggled: Appearance.colors.colSecondaryContainerActive
                                toggled: GlobalStates.sidebarRightOpen
                                property color colText: toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0

                                Behavior on colText {
                                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                                }

                                onPressed: {
                                    HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:sidebarRightToggle]])")
                                }

                                MaterialSymbol {
                                    id: rightSidebarIcon
                                    anchors.centerIn: parent
                                    text: "space_dashboard"
                                    iconSize: bar.sidebarButtonIconSize
                                    color: rightSidebarButton.colText
                                }
                            }

                            SysTray {
                                id: systemTrayWidget
                                bar: barRoot
                                visible: ConfigOptions.bar.modules.showSystemTray
                                    && barRoot.useShortenedForm === 0
                                Layout.rightMargin: rightSidebarButton.visible ? 0 : Appearance.spacing.xs
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                            }

                            MinimizedWindows {
                                bar: barRoot
                                visible: ConfigOptions.bar.modules.showMinimizedWindows
                                    && minimizedWindows.length > 0
                                Layout.rightMargin: rightSidebarButton.visible || systemTrayWidget.visible
                                    ? 0 : Appearance.spacing.xs
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                            }


                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                            }
                        }
                    }
                }
            }

            // Round decorators
            Item {
                anchors {
                    left: parent.left
                    right: parent.right
                    // top: barContent.bottom
                    top: ConfigOptions.bar.bottom ? undefined : barContent.bottom
                    bottom: ConfigOptions.bar.bottom ? barContent.top : undefined
                }
                height: Appearance.rounding.screenRounding
                visible: bar.showBarBackground && !GlobalStates.gameMode

                RoundCorner {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    size: Appearance.rounding.screenRounding
                    corner: ConfigOptions.bar.bottom ? cornerEnum.bottomLeft : cornerEnum.topLeft
                    color: bar.showBarBackground ? Appearance.colors.colLayer0 : "transparent"
                    opacity: 1.0 - Appearance.transparency
                }
                RoundCorner {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    size: Appearance.rounding.screenRounding
                    corner: ConfigOptions.bar.bottom ? cornerEnum.bottomRight : cornerEnum.topRight
                    color: bar.showBarBackground ? Appearance.colors.colLayer0 : "transparent"
                    opacity: 1.0 - Appearance.transparency
                }
            }

        }

    }

}
