import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland as HyprlandApi
import Quickshell.Services.Pipewire

Item {
    id: root
    property bool borderless: ConfigOptions.bar.borderless
    implicitWidth: rowLayout.implicitWidth + rowLayout.spacing * 2
    implicitHeight: rowLayout.implicitHeight

    RowLayout {
        id: rowLayout

        spacing: 4
        anchors.centerIn: parent

        Loader {
            active: ConfigOptions.bar.utilButtons.showScreenSnip
            visible: ConfigOptions.bar.utilButtons.showScreenSnip
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: ScreenClip.open(false)
                altAction: () => ScreenClip.showOptions()
                MaterialSymbol {
                    horizontalAlignment: Qt.AlignHCenter
                    fill: 1
                    text: "screenshot_region"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer2
                }
            }
        }

        Loader {
            active: ConfigOptions.bar.utilButtons.showScreenSnipDelayed
            visible: ConfigOptions.bar.utilButtons.showScreenSnipDelayed
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: ScreenClip.countdown > 0 ? ScreenClip.cancelDelayed() : ScreenClip.open(true)
                altAction: () => ScreenClip.showOptions()
                Item {
                    implicitWidth: snipIcon.implicitWidth
                    implicitHeight: snipIcon.implicitHeight

                    MaterialSymbol {
                        id: snipIcon
                        anchors.centerIn: parent
                        horizontalAlignment: Qt.AlignHCenter
                        fill: 1
                        text: "timer"
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colOnLayer2
                        visible: ScreenClip.countdown === 0
                    }
                    StyledText {
                        anchors.centerIn: parent
                        visible: ScreenClip.countdown > 0
                        text: ScreenClip.countdown
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.Bold
                        color: Appearance.colors.colOnLayer2
                    }
                }
            }
        }

        Loader {
            active: ConfigOptions.bar.utilButtons.showFileManager
            visible: ConfigOptions.bar.utilButtons.showFileManager
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: HyprlandApi.Hyprland.dispatch("hl.dsp.exec_cmd([[dolphin]])")
                MaterialSymbol {
                    horizontalAlignment: Qt.AlignHCenter
                    fill: 0
                    text: "folder_open"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer2
                }
            }
        }

        Loader {
            active: ConfigOptions.bar.utilButtons.showClipboard
            visible: ConfigOptions.bar.utilButtons.showClipboard
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:overviewClipboardToggle]])")
                MaterialSymbol {
                    horizontalAlignment: Qt.AlignHCenter
                    fill: 0
                    text: "content_paste_search"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer2
                }
            }
        }

        Loader {
            active: ConfigOptions.bar.utilButtons.showColorPicker
            visible: ConfigOptions.bar.utilButtons.showColorPicker
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: HyprlandApi.Hyprland.dispatch("hl.dsp.exec_cmd([[hyprpicker -a]])")
                MaterialSymbol {
                    horizontalAlignment: Qt.AlignHCenter
                    fill: 1
                    text: "colorize"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer2
                }
            }
        }

        Loader {
            active: ConfigOptions.bar.utilButtons.showKeyboardToggle
            visible: ConfigOptions.bar.utilButtons.showKeyboardToggle
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:oskToggle]])")
                MaterialSymbol {
                    horizontalAlignment: Qt.AlignHCenter
                    fill: 0
                    text: "keyboard"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer2
                }
            }
        }

        Loader {
            id: micToggleLoader
            active: ConfigOptions.bar.utilButtons.showMicToggle
            visible: ConfigOptions.bar.utilButtons.showMicToggle
            Component.onCompleted: if (active) MicLevel.subscribe()
            Component.onDestruction: if (active) MicLevel.unsubscribe()
            onActiveChanged: active ? MicLevel.subscribe() : MicLevel.unsubscribe()
            sourceComponent: CircleUtilButton {
                Layout.alignment: Qt.AlignVCenter
                onClicked: HyprlandApi.Hyprland.dispatch("hl.dsp.exec_cmd([[wpctl set-mute @DEFAULT_SOURCE@ toggle]])")
                Item {
                    property real ringGap: 12 // breathing room between icon and ring

                    implicitWidth: micSymbol.implicitWidth + ringGap
                    implicitHeight: micSymbol.implicitHeight + ringGap

                    MicLevelRing {
                        anchors.centerIn: parent
                        width: Math.max(parent.width, parent.height)
                        height: width
                        level: MicLevel.level
                        active: !(Pipewire.defaultAudioSource?.audio?.muted ?? true)
                    }

                    MaterialSymbol {
                        id: micSymbol
                        anchors.centerIn: parent
                        horizontalAlignment: Qt.AlignHCenter
                        fill: 0
                        text: Pipewire.defaultAudioSource?.audio?.muted ? "mic_off" : "mic"
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colOnLayer2
                    }
                }
            }
        }

        Loader {
            active: ConfigOptions.bar.utilButtons.showDarkModeToggle
            visible: ConfigOptions.bar.utilButtons.showDarkModeToggle
            sourceComponent: CircleUtilButton {
                id: darkToggleBtn
                property bool isDark: Appearance.m3colors.darkmode
                Layout.alignment: Qt.AlignVCenter
                onClicked: event => {
                    darkToggleBtn.isDark = !darkToggleBtn.isDark
                    Quickshell.execDetached([Directories.wallpaperToolPath, "--mode", darkToggleBtn.isDark ? "dark" : "light", "--noswitch"])
                }
                MaterialSymbol {
                    horizontalAlignment: Qt.AlignHCenter
                    fill: 0
                    text: darkToggleBtn.isDark ? "light_mode" : "dark_mode"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer2
                }
            }
        }
    }
}
