import QtQuick
import QtQuick.Layouts
import qs.Modules.Common

ColumnLayout { // Window content with navigation rail and content pane
    id: root
    property bool expanded: true
    property int currentIndex: 0
    spacing: Appearance.spacing.sm
}
