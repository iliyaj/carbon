import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland as HyprlandApi
import qs.Services
import qs.Modules.Common
import qs.Modules.Common.Functions
import qs.Modules.Common.Widgets

ContentPage {
    id: root

    forceWidth: true

    readonly property DesktopEntry openLogiEntry: Array.from(DesktopEntries.applications.values)
        .find(entry => entry.id === "openlogi") ?? null

    function openOpenLogi(): void {
        const window = HyprlandData.windowList.find(client => client.class === root.openLogiEntry.startupClass)
        if (window?.address) {
            const address = LuaUtils.stringLiteral(`address:${window.address}`)
            HyprlandApi.Hyprland.dispatch(`hl.dsp.focus({ window = ${address} })`)
            return
        }

        root.openLogiEntry.execute()
    }

    ContentSection {
        title: qsTr("Notes")

        ConfigSwitch {
            text: qsTr("Auto Title and Tags via OpenRouter API")
            checked: ConfigOptions.notes.aiEnabled
            enabled: !ConfigLoader.firstLoad
            onCheckedChanged: ConfigLoader.setConfigValueAndSave("notes.aiEnabled", checked)
        }
    }

    ContentSection {
        title: "Audio"

        ConfigSwitch {
            text: "Earbang protection"
            checked: ConfigOptions.audio.protection.enable
            onCheckedChanged: {
                ConfigLoader.setConfigValueAndSave("audio.protection.enable", checked);
            }
            StyledToolTip {
                content: "Prevents abrupt increments and restricts volume limit"
            }
        }
        ConfigRow {
            // uniform: true
            ConfigSpinBox {
                text: "Max allowed increase"
                value: ConfigOptions.audio.protection.maxAllowedIncrease
                from: 0
                to: 100
                stepSize: 2
                onValueChanged: {
                    ConfigLoader.setConfigValueAndSave("audio.protection.maxAllowedIncrease", value);
                }
            }
            ConfigSpinBox {
                text: "Volume limit"
                value: ConfigOptions.audio.protection.maxAllowed
                from: 0
                to: 100
                stepSize: 2
                onValueChanged: {
                    ConfigLoader.setConfigValueAndSave("audio.protection.maxAllowed", value);
                }
            }
        }
    }
    ContentSection {
        title: "Battery"

        ConfigRow {
            uniform: true
            ConfigSpinBox {
                text: "Low warning"
                value: ConfigOptions.battery.low
                from: 0
                to: 100
                stepSize: 5
                onValueChanged: {
                    ConfigLoader.setConfigValueAndSave("battery.low", value);
                }
            }
            ConfigSpinBox {
                text: "Critical warning"
                value: ConfigOptions.battery.critical
                from: 0
                to: 100
                stepSize: 5
                onValueChanged: {
                    ConfigLoader.setConfigValueAndSave("battery.critical", value);
                }
            }
        }
        ConfigRow {
            uniform: true
            ConfigSwitch {
                text: "Automatic suspend"
                checked: ConfigOptions.battery.automaticSuspend
                onCheckedChanged: {
                    ConfigLoader.setConfigValueAndSave("battery.automaticSuspend", checked);
                }
                StyledToolTip {
                    content: "Automatically suspends the system when battery is low"
                }
            }
            ConfigSpinBox {
                text: "Suspend at"
                value: ConfigOptions.battery.suspend
                from: 0
                to: 100
                stepSize: 5
                onValueChanged: {
                    ConfigLoader.setConfigValueAndSave("battery.suspend", value);
                }
            }
        }
    }

    ContentSection {
        title: "Networking"
        MaterialTextField {
            Layout.fillWidth: true
            placeholderText: "User agent (for services that require it)"
            text: ConfigOptions.networking.userAgent
            wrapMode: TextEdit.Wrap
            onTextChanged: {
                ConfigLoader.setConfigValueAndSave("networking.userAgent", text);
            }
        }
    }

    ContentSection {
        title: "Resources"
        ConfigSpinBox {
            text: "Polling interval (ms)"
            value: ConfigOptions.resources.updateInterval
            from: 100
            to: 10000
            stepSize: 100
            onValueChanged: {
                ConfigLoader.setConfigValueAndSave("resources.updateInterval", value);
            }
        }
    }

    ContentSection {
        title: "Configuration files"
        ConfigRow {
            RippleButtonWithIcon {
                materialIcon: "edit"
                mainText: "Edit shell config"
                onClicked: {
                    Quickshell.execDetached(["bash", `${Directories.scriptPath}/edit-config.sh`, Directories.shellConfigPath, ConfigOptions.apps.terminal]);
                }
                StyledToolTip {
                    content: "Edit config.json, the shell's own settings file"
                }
            }
            RippleButtonWithIcon {
                materialIcon: "apps"
                mainText: "Edit default applications"
                onClicked: {
                    Quickshell.execDetached(["bash", `${Directories.scriptPath}/edit-config.sh`, Directories.mimeappsPath, ConfigOptions.apps.terminal]);
                }
                StyledToolTip {
                    content: "Edit mimeapps.list, the XDG default application associations"
                }
            }
        }
    }

    ContentSection {
        title: "Devices"

        RippleButtonWithIcon {
            visible: root.openLogiEntry !== null
            materialIcon: "mouse"
            mainText: qsTr("Open OpenLogi")
            onClicked: root.openOpenLogi()
            StyledToolTip {
                content: qsTr("Configure Logitech mouse buttons, DPI and SmartShift")
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.openLogiEntry === null
            text: qsTr("OpenLogi is not installed. Install it from the AUR to configure Logitech devices: yay -S openlogi-bin")
            color: Appearance.m3colors.m3outline
            wrapMode: Text.Wrap
        }
    }

}
