import qs.Services
import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Modules.Common.Functions
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland as HyprlandApi

QuickToggleButton {
    toggled: Network.networkName.length > 0 && Network.networkName != "lo"
    buttonIcon: Network.materialSymbol
    onClicked: {
        toggleNetwork.running = true
    }
    altAction: () => {
        const command = Network.ethernet ? ConfigOptions.apps.networkEthernet : ConfigOptions.apps.network
        Quickshell.execDetached(["bash", "-c", command])
        HyprlandApi.Hyprland.dispatch("hl.dsp.global([[quickshell:sidebarRightClose]])")
    }
    Process {
        id: toggleNetwork
        command: ["bash", "-c", "nmcli radio wifi | grep -q enabled && nmcli radio wifi off || nmcli radio wifi on"]
        onRunningChanged: {
            if(!running) {
                Network.update()
            }
        }
    }
    StyledToolTip {
        content: StringUtils.format(qsTr("{0} | Right-click to configure"), Network.networkName)
    }
}
