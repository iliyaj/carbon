import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Modules.Common.Functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RippleButton {
    id: button
    property string day
    property int isToday
    property bool bold

    Layout.fillWidth: false
    Layout.fillHeight: false
    implicitWidth: 38;
    implicitHeight: 38;

    toggled: (isToday == 1)
    buttonRadius: Appearance.rounding.small

    contentItem: StyledText {
        anchors.fill: parent
        text: button.day
        horizontalAlignment: Text.AlignHCenter
        font.weight: button.bold ? Font.DemiBold : Font.Normal
        color: (button.isToday == 1) ? Appearance.m3colors.m3onPrimary :
            (button.isToday == 0) ? Appearance.colors.colOnLayer1 :
            Appearance.colors.colOutlineVariant

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }
}
