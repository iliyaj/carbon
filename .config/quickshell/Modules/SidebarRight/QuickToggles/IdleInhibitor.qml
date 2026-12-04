import qs.Modules.Common.Widgets
import qs.Services

QuickToggleButton {
    buttonIcon: "coffee"
    toggled: Idle.inhibit
    onClicked: Idle.toggleInhibit()
    StyledToolTip {
        content: qsTr("Keep system awake")
    }
}
