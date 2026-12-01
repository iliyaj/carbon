import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Services
import QtQuick
import Quickshell

QuickToggleButton {
    buttonIcon: "web_asset"
    toggled: ConfigOptions.windows.showWindowControls

    onClicked: {
        const enabled = !ConfigOptions.windows.showWindowControls;
        ConfigLoader.setConfigValueAndSave("windows.showWindowControls", enabled);
        applyTimer.restart(); // keep the compositor work off the click
    }

    Timer {
        id: applyTimer
        interval: 200
        onTriggered: {
            ConfigLoader.flushConfig(); // reload re-reads config.json
            Quickshell.execDetached(["hyprctl", "reload"]);
        }
    }

    StyledToolTip {
        content: qsTr("Window controls")
    }
}
