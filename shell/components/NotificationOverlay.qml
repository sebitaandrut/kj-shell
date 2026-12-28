import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../i18n"
import "../services"
import "ui"

// Centered toast overlay below TopBar with ceramic water-drop absorption into TopBar's bell.
// Lazy-loaded strictly while toasts exist (0 RAM/CPU at rest).
Loader {
    id: notificationLoader
    active: !LockService.locked && NotificationService.toasts.length > 0
    sourceComponent: notificationWindowComponent

    Component {
        id: notificationWindowComponent

        PanelWindow {
            id: overlayWindow

            readonly property real screenW: (screen && screen.width > 0) ? screen.width : 2560

            anchors {
                top: true
            }
            margins {
                top: 0
            }

            // Bounded swapchain covering the island + centered toast column (no 2560x1440 buffer)
            implicitWidth: Math.max(760, Math.round(NotificationService.barWidth + 120))
            implicitHeight: 400
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"

            // Click-through everywhere except over active toast cards (TopBar stays 100% interactive)
            mask: Region {
                item: toastColumn
            }

            WlrLayershell.namespace: "kj-notifications"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Column {
                id: toastColumn
                anchors.horizontalCenter: parent.horizontalCenter
                y: Theme.popoverTopOffset + 2
                width: 288
                spacing: Theme.space2

                move: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: Theme.motionEnabled ? Math.round(160 * Theme.motionScale) : 0
                        easing.type: Easing.OutCubic
                    }
                }

                Repeater {
                    model: NotificationService.toasts

                    delegate: Item {
                        id: toastSlot
                        required property var modelData

                        readonly property string notifLevel: (modelData && modelData.level)
                            ? modelData.level
                            : ((modelData && modelData.critical) ? "error" : "normal")
                        readonly property bool isCritical: notifLevel === "error"
                        readonly property bool isWarning: notifLevel === "warning"
                        readonly property bool isCapture: Boolean(
                            modelData && (modelData.appName || "") === Strings.captureAppName
                        )

                        readonly property real fullW: toastColumn.width
                        readonly property real fullH: Math.max(54, toastBento.implicitHeight + 24)

                        width: fullW
                        height: fullH

                        property bool exiting: false
                        property bool absorbing: false
                        property string pendingEndAction: ""

                        readonly property bool isHovered: toastHover.hovered
                        readonly property int toastDurationMs: (modelData && modelData.expiresAt > 0)
                            ? Math.max(600, modelData.expiresAt - Date.now())
                            : NotificationService.defaultTimeoutMs

                        // Animated shell properties for entrance, hover micro-lift, and clean slide-right archive
                        property real offsetX: 0
                        property real offsetY: Theme.motionEnabled ? -12 : 0
                        property real hoverY: isHovered && !exiting && !absorbing ? -2 : 0
                        property real progressRatio: 1.0

                        Behavior on hoverY {
                            enabled: Theme.motionEnabled
                            NumberAnimation { duration: Math.round(130 * Theme.motionScale); easing.type: Easing.OutCubic }
                        }

                        onIsHoveredChanged: {
                            if (!modelData || exiting || absorbing) {
                                return;
                            }
                            if (isHovered) {
                                if (progressAnim.running) {
                                    progressAnim.pause();
                                }
                                NotificationService.pauseToast(modelData.id);
                            } else {
                                NotificationService.resumeToast(modelData.id);
                                if (progressAnim.paused) {
                                    progressAnim.resume();
                                }
                            }
                        }

                        function triggerExit(action) {
                            if (exiting || absorbing) {
                                return;
                            }
                            exiting = true;
                            pendingEndAction = action;
                            progressAnim.stop();
                            enterAnim.stop();
                            exitAnim.restart();
                        }

                        function startAbsorption() {
                            if (exiting || absorbing) {
                                return;
                            }
                            absorbing = true;
                            progressAnim.stop();
                            enterAnim.stop();
                            absorbAnim.restart();
                        }

                        Component.onCompleted: {
                            enterAnim.restart();
                            if (!modelData) {
                                return;
                            }
                            // Every change to NotificationService.toasts rebuilds all delegates, so a toast can be
                            // recreated mid-absorption or while paused by a hover the new delegate never saw.
                            // Pick that state back up, otherwise the toast never expires.
                            if (modelData.absorbing) {
                                startAbsorption();
                                return;
                            }
                            if (modelData.paused) {
                                NotificationService.resumeToast(modelData.id);
                            }
                            if (modelData.expiresAt > 0) {
                                progressAnim.duration = Math.max(600, modelData.expiresAt - Date.now());
                                progressAnim.restart();
                            }
                        }

                        // Smooth 2px Coral countdown bar (pauses automatically on hover)
                        NumberAnimation {
                            id: progressAnim
                            target: toastSlot
                            property: "progressRatio"
                            from: 1.0
                            to: 0.0
                            duration: NotificationService.defaultTimeoutMs
                            easing.type: Easing.Linear
                        }

                        Connections {
                            target: NotificationService
                            function onToastExpiring(entryId) {
                                if (toastSlot.modelData && toastSlot.modelData.id === entryId) {
                                    toastSlot.startAbsorption();
                                }
                            }
                        }

                        // Soft downward reveal centered beneath the island (180ms OutCubic)
                        ParallelAnimation {
                            id: enterAnim
                            NumberAnimation {
                                target: toastSlot; property: "offsetY"
                                from: Theme.motionEnabled ? -12 : 0; to: 0
                                duration: Theme.motionEnabled ? Math.round(180 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: toastCard; property: "opacity"
                                from: Theme.motionEnabled ? 0.0 : 1.0; to: 1.0
                                duration: Theme.motionEnabled ? Math.round(180 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                        }

                        // Clean manual dismissal (no absorption)
                        ParallelAnimation {
                            id: exitAnim
                            onFinished: {
                                if (!toastSlot.modelData) {
                                    return;
                                }
                                if (toastSlot.pendingEndAction === "activate") {
                                    NotificationService.activate(toastSlot.modelData);
                                } else {
                                    NotificationService.dismiss(toastSlot.modelData.id);
                                }
                            }
                            NumberAnimation {
                                target: toastSlot; property: "offsetY"
                                to: -10
                                duration: Theme.motionEnabled ? Math.round(120 * Theme.motionScale) : 0
                                easing.type: Easing.InCubic
                            }
                            NumberAnimation {
                                target: toastCard; property: "opacity"
                                to: 0.0
                                duration: Theme.motionEnabled ? Math.round(120 * Theme.motionScale) : 0
                                easing.type: Easing.InCubic
                            }
                        }

                        // Clean slide-right archive transition (paired with Coral bell ping in TopBar)
                        ParallelAnimation {
                            id: absorbAnim
                            onFinished: {
                                if (toastSlot.modelData) {
                                    NotificationService.completeAbsorption(toastSlot.modelData.id);
                                }
                            }
                            NumberAnimation {
                                target: toastSlot; property: "offsetX"
                                to: 34
                                duration: Theme.motionEnabled ? Math.round(180 * Theme.motionScale) : 0
                                easing.type: Easing.InCubic
                            }
                            NumberAnimation {
                                target: toastCard; property: "opacity"
                                to: 0.0
                                duration: Theme.motionEnabled ? Math.round(160 * Theme.motionScale) : 0
                                easing.type: Easing.InCubic
                            }
                        }

                        // 1-layer ceramic toast (radius 13, elevated surface + Coral hover border + 2px Coral timer bar)
                        Rectangle {
                            id: toastCard
                            anchors.centerIn: parent
                            width: toastSlot.fullW
                            height: toastSlot.fullH
                            radius: 13
                            color: Theme.surfaceCard
                            border.width: Theme.borderWidth
                            border.color: toastSlot.isCritical
                                ? Theme.dangerBorder
                                : (toastSlot.isWarning
                                    ? Theme.warningBorder
                                    : (toastSlot.isHovered ? Theme.accentBorder : Theme.borderFrosted))
                            clip: true
                            opacity: Theme.motionEnabled ? 0.0 : 1.0
                            transform: Translate {
                                x: toastSlot.offsetX
                                y: toastSlot.offsetY + toastSlot.hoverY
                            }

                            Behavior on border.color {
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            HoverHandler {
                                id: toastHover
                            }

                            StateOverlay {
                                hovered: toastSlot.isHovered
                            }

                            // 2px inset pill countdown bar (stays strictly inside radius: 13 corners without FBO masking)
                            Rectangle {
                                visible: !toastSlot.absorbing && !toastSlot.exiting
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                anchors.bottomMargin: 4
                                height: 2
                                radius: 1
                                color: Theme.surfaceTrack

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: Math.max(0, Math.round(parent.width * toastSlot.progressRatio))
                                    radius: 1
                                    color: toastSlot.isCritical
                                        ? Theme.danger
                                        : (toastSlot.isWarning ? Theme.warning : Theme.accent)
                                }
                            }

                            Item {
                                id: toastBento
                                width: toastSlot.fullW - 20
                                implicitHeight: Math.max(24, textCol.implicitHeight)
                                height: implicitHeight
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 10

                                Item {
                                    width: parent.width
                                    height: Math.max(24, textCol.implicitHeight)

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: toastSlot.triggerExit("activate")
                                    }

                                    // 24x24 semantic Lucide badge
                                    Rectangle {
                                        id: iconBadge
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        width: 24
                                        height: 24
                                        radius: Theme.bentoRowRadius
                                        color: toastSlot.isCritical
                                            ? Theme.dangerSubtle
                                            : (toastSlot.isWarning ? Theme.warningSubtle : Theme.surfaceActive)
                                        border.width: (toastSlot.isCritical || toastSlot.isWarning) ? Theme.borderWidth : 0
                                        border.color: toastSlot.isCritical
                                            ? Theme.dangerBorder
                                            : (toastSlot.isWarning ? Theme.warningBorder : "transparent")

                                        Icon {
                                            anchors.centerIn: parent
                                            name: toastSlot.isCritical
                                                ? "alert-circle"
                                                : (toastSlot.isWarning ? "alert-triangle" : (toastSlot.isCapture ? "crop" : "bell"))
                                            size: 14
                                            color: toastSlot.isCritical
                                                ? Theme.danger
                                                : (toastSlot.isWarning ? Theme.warning : Theme.textOnActive)
                                        }
                                    }

                                    Column {
                                        id: textCol
                                        anchors.left: iconBadge.right
                                        anchors.leftMargin: Theme.space2
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        spacing: 2

                                        Item {
                                            width: parent.width
                                            height: 16

                                            UiText {
                                                anchors.left: parent.left
                                                anchors.right: closeBtn.left
                                                anchors.rightMargin: Theme.space1
                                                anchors.verticalCenter: parent.verticalCenter
                                                role: "micro"
                                                text: (toastSlot.modelData && toastSlot.modelData.appName)
                                                    ? toastSlot.modelData.appName
                                                    : Strings.notificationFallbackApp
                                                color: toastSlot.isCritical
                                                    ? Theme.danger
                                                    : (toastSlot.isWarning ? Theme.warning : Theme.textMuted)
                                                elide: Text.ElideRight
                                            }

                                            Rectangle {
                                                id: closeBtn
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 18
                                                height: 18
                                                radius: 5
                                                color: "transparent"

                                                StateOverlay {
                                                    hovered: closeMouse.containsMouse
                                                    pressed: closeMouse.pressed
                                                }

                                                Icon {
                                                    anchors.centerIn: parent
                                                    name: "x"
                                                    size: 12
                                                    color: (closeMouse.containsMouse || toastSlot.isHovered) ? Theme.textPrimary : Theme.textMuted
                                                }

                                                MouseArea {
                                                    id: closeMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: toastSlot.triggerExit("dismiss")
                                                }
                                            }
                                        }

                                        UiText {
                                            width: parent.width
                                            visible: Boolean(toastSlot.modelData && toastSlot.modelData.summary)
                                            role: "title"
                                            text: toastSlot.modelData ? toastSlot.modelData.summary : ""
                                            color: Theme.textPrimary
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }

                                        UiText {
                                            width: parent.width
                                            visible: Boolean(toastSlot.modelData && toastSlot.modelData.body)
                                            role: "caption"
                                            text: toastSlot.modelData ? toastSlot.modelData.body : ""
                                            color: Theme.textSecondary
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 4
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
