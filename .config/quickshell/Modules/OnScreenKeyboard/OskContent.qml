import qs.Modules.Common
import "layouts.js" as Layouts
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

Item {
    id: root
    property var activeLayoutName: ConfigOptions?.osk.layout ?? Layouts.defaultLayout
    property var layouts: Layouts.byName
    property var currentLayout: layouts[activeLayoutName]

    implicitWidth: keyRows.implicitWidth
    implicitHeight: keyRows.implicitHeight

    ColumnLayout {
        id: keyRows
        anchors.fill: parent
        spacing: 5

        Repeater {
            model: root.currentLayout.keys

            delegate: RowLayout {
                id: keyRow
                required property var modelData
                spacing: 5

                Repeater {
                    model: keyRow.modelData
                    // A normal key looks like this: {label: "a", labelShift: "A", shape: "normal", keycode: 30, type: "normal"}
                    delegate: OskKey {
                        required property var modelData
                        keyData: modelData
                    }
                }
            }
        }
    }
}
