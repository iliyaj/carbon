pragma ComponentBehavior: Bound

import qs.Modules.Common
import qs.Services
import qs.Modules.Common.Functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Services.Notifications

/**
 * A group of notifications from the same app.
 * Similar to Android's notifications
 */
Item { // Notification group area
    id: root
    required property int index
    property var notificationGroup
    // A removed ListView delegate outlives its model data during the exit transition.
    property var displayGroup: ({
        "appName": "",
        "appIcon": "",
        "time": 0,
        "notifications": [],
        "mainImage": "",
        "iconSummary": "",
        "latestImage": "",
        "title": "",
    })
    property var notifications: displayGroup.notifications
    property int notificationCount: notifications.length
    property bool multipleNotifications: notificationCount > 1
    property bool expanded: popup && displayGroup.appName === "Screen clipping"
    property bool popup: false
    readonly property var popupNotification: popup ? (notifications[0] ?? null) : null
    readonly property bool popupClosing: popupNotification?.popupClosing ?? false
    property real padding: 10
    property real popupEnterOffset: popup ? Appearance.sizes.notificationPopupWidth + dismissOvershoot : 0
    implicitHeight: background.implicitHeight

    property real dragConfirmThreshold: 70 // Drag further to discard notification
    property real dismissOvershoot: 20 // Account for gaps and bouncy animations
    property var dismissIds: []
    property var qmlParent: root.ListView.view
    property var parentDragIndex: qmlParent?.dragIndex ?? -1
    property var parentDragDistance: qmlParent?.dragDistance ?? 0
    property var dragIndexDiff: Math.abs(parentDragIndex - root.index)
    property real xOffset: dragIndexDiff == 0 ? Math.max(0, parentDragDistance) :
        parentDragDistance > dragConfirmThreshold ? 0 :
        dragIndexDiff == 1 ? Math.max(0, parentDragDistance * 0.3) :
        dragIndexDiff == 2 ? Math.max(0, parentDragDistance * 0.1) : 0

    // A single card's title is its summary, unless the message lives in the summary itself
    // (empty body), in which case the item renders it as the wrapping body and the app names it.
    function titleFor(notification, multiple) {
        if (multiple)
            return notification?.appName ?? "";
        if (String(notification?.body ?? "").trim().length > 0)
            return notification?.summary ?? "";
        return String(notification?.appName ?? "").trim() || (notification?.summary ?? "");
    }

    function captureGroup(group) {
        if (!group || !group.notifications || group.notifications.length === 0)
            return;

        const notifications = group.notifications.slice();
        const first = notifications[0];
        const latest = notifications[notifications.length - 1];
        const multiple = notifications.length > 1;
        root.displayGroup = {
            "appName": group.appName ?? "",
            "appIcon": group.appIcon ?? "",
            "time": group.time ?? 0,
            "notifications": notifications,
            "mainImage": multiple ? "" : (first?.image ?? ""),
            "iconSummary": latest?.summary ?? "",
            "latestImage": latest?.image ?? "",
            "title": root.titleFor(first, multiple),
        };
    }

    onNotificationGroupChanged: captureGroup(notificationGroup)
    Component.onCompleted: captureGroup(notificationGroup)

    property bool timeoutDismissal: false

    function destroyWithAnimation(timeoutDismissal = false) {
        if (destroyAnimation.running)
            return;

        root.timeoutDismissal = timeoutDismissal;
        root.dismissIds = root.notifications.map(notif => notif.id);
        if (root.qmlParent) root.qmlParent.resetDrag()
        background.anchors.leftMargin = background.anchors.leftMargin; // Break binding
        destroyAnimation.running = true;
    }

    SequentialAnimation { // Drag finish animation
        id: destroyAnimation
        running: false

        NumberAnimation {
            target: background.anchors
            property: "leftMargin"
            to: root.width + root.dismissOvershoot
            duration: Appearance.animation.elementMove.duration
            easing.type: Appearance.animation.elementMove.type
            easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
        }
        onFinished: () => {
            if (root.timeoutDismissal)
                root.dismissIds.forEach(id => Notifications.finishPopupTimeout(id));
            else
                Notifications.discardNotifications(root.dismissIds);
        }
    }

    onPopupClosingChanged: {
        if (popupClosing)
            root.destroyWithAnimation(true);
    }

    NumberAnimation {
        id: popupEnterAnimation
        target: root
        property: "popupEnterOffset"
        from: Appearance.sizes.notificationPopupWidth + root.dismissOvershoot
        to: 0
        duration: Appearance.animation.elementMoveFast.duration
        easing.type: Appearance.animation.elementMoveFast.type
        easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
    }

    Timer {
        interval: 0
        running: root.popup
        onTriggered: popupEnterAnimation.start()
    }

    function toggleExpanded() {
        if (expanded) implicitHeightAnim.enabled = true;
        else implicitHeightAnim.enabled = false;
        root.expanded = !root.expanded;
    }

    function applyPopupHover() {
        root.notifications.forEach(notif => {
            if (popupHoverHandler.hovered)
                Notifications.pausePopupTimeout(notif.id);
            else
                Notifications.resumePopupTimeout(notif.id);
        });
    }

    function invokeOnlyNotificationDefaultAction() {
        if (root.notificationCount !== 1)
            return;

        const notification = root.notifications[0];
        const action = notification.actions.find(candidate => candidate.identifier === "default") ?? null;
        if (!action)
            return;

        Notifications.attemptInvokeAction(notification.id, action.identifier);
    }

    // A passive handler stays hovered while action buttons take the pointer, unlike MouseArea.containsMouse.
    HoverHandler {
        id: popupHoverHandler
        enabled: root.popup
        onHoveredChanged: root.applyPopupHover()
    }

    onNotificationsChanged: {
        if (popupHoverHandler.hovered)
            root.applyPopupHover();
    }

    DragManager { // Drag manager
        id: dragManager
        anchors.fill: parent
        interactive: !root.expanded || root.notificationCount === 1
        automaticallyReset: false
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton)
                root.toggleExpanded();
            else if (mouse.button === Qt.MiddleButton)
                root.destroyWithAnimation();
            else if (mouse.button === Qt.LeftButton && !dragManager.movedBeyondClickThreshold)
                root.invokeOnlyNotificationDefaultAction();
        }

        onDraggingChanged: () => {
            if (dragging && root.qmlParent) {
                root.qmlParent.dragIndex = root.index ?? root.parent?.children.indexOf(root) ?? 0;
            }
        }

        onDragDiffXChanged: () => {
            if (root.qmlParent) root.qmlParent.dragDistance = dragDiffX;
        }

        onDragReleased: (diffX, diffY) => {
            if (diffX > root.dragConfirmThreshold)
                root.destroyWithAnimation();
            else
                dragManager.resetDrag();
        }
    }

    StyledRectangularShadow {
        target: background
        visible: root.popup
    }
    Rectangle { // Background of the notification
        id: background
        anchors.left: parent.left
        width: parent.width
        color: Appearance.colors.colSurfaceContainer
        radius: Appearance.rounding.normal
        anchors.leftMargin: root.xOffset + root.popupEnterOffset

        Behavior on anchors.leftMargin {
            enabled: !dragManager.dragging && !popupEnterAnimation.running
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }

        clip: true
        implicitHeight: root.expanded ?
            row.implicitHeight + root.padding * 2 :
            (root.multipleNotifications ?
                Math.min(80, row.implicitHeight + root.padding * 2) :
                row.implicitHeight + root.padding * 2)

        Behavior on implicitHeight {
            id: implicitHeightAnim
            enabled: false
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        RowLayout { // Left column for icon, right column for content
            id: row
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: root.padding
            spacing: 10

            NotificationAppIcon { // Icons
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: false
                Layout.fillHeight: false
                image: root.displayGroup.mainImage
                appIcon: root.displayGroup.appIcon
                summary: root.displayGroup.iconSummary
            }

            ColumnLayout { // Content
                id: contentColumn
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.alignment: Qt.AlignTop
                spacing: root.expanded ? (root.multipleNotifications ?
                    (root.displayGroup.latestImage != "") ? 35 :
                    5 : 0) : 0
                // spacing: 00
                Behavior on spacing {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                Item { // App name (or summary when there's only 1 notif) and time
                    id: topRow
                    // spacing: 0
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    property real fontSize: Appearance.font.pixelSize.smaller
                    property bool showAppName: root.multipleNotifications
                    implicitHeight: Math.max(topTextRow.implicitHeight, expandButton.implicitHeight)

                    RowLayout {
                        id: topTextRow
                        anchors.left: parent.left
                        anchors.right: expandButton.left
                        anchors.top: parent.top
                        spacing: 5
                        StyledText {
                            id: appName
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            text: root.displayGroup.title
                            font.pixelSize: topRow.showAppName ?
                                topRow.fontSize :
                                Appearance.font.pixelSize.small
                            color: topRow.showAppName ?
                                Appearance.colors.colSubtext :
                                Appearance.colors.colOnLayer2
                        }
                        StyledText {
                            id: timeText
                            // Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            Layout.rightMargin: 10
                            horizontalAlignment: Text.AlignLeft
                            text: NotificationUtils.getFriendlyNotifTimeString(root.displayGroup.time)
                            font.pixelSize: topRow.fontSize
                            color: Appearance.colors.colSubtext
                        }
                    }
                    NotificationGroupExpandButton {
                        id: expandButton
                        anchors.right: parent.right
                        anchors.top: parent.top
                        count: root.notificationCount
                        expanded: root.expanded
                        fontSize: topRow.fontSize
                        onClicked: { root.toggleExpanded() }
                    }
                }

                StyledListView { // Notification body (expanded)
                    id: notificationsColumn
                    implicitHeight: contentHeight
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    Layout.alignment: Qt.AlignTop
                    spacing: root.expanded ? 5 : 3
                    // clip: true
                    interactive: false
                    Behavior on spacing {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                    model: ScriptModel {
                        values: root.expanded ? root.notifications.slice().reverse() :
                            root.notifications.slice().reverse().slice(0, 2)
                        objectProp: "id"
                    }
                    delegate: NotificationItem {
                        required property var modelData
                        notificationObject: modelData
                        expanded: root.expanded
                        onlyNotification: (root.notificationCount === 1)
                        opacity: (!root.expanded && index == 1 && root.notificationCount > 2) ? 0.5 : 1
                        visible: root.expanded || (index < 2)
                        width: ListView.view.width
                        height: implicitHeight
                        onDismissGroupRequested: root.destroyWithAnimation()
                    }
                }

            }
        }
    }
}
