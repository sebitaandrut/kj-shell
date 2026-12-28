import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"
import "ui"

Loader {
    id: captureOverlayLoader
    active: !LockService.locked && CaptureService.overlayOpen && CaptureService.frozenImagePath.length > 0
    sourceComponent: captureOverlayComponent

    Component {
        id: captureOverlayComponent

        PanelWindow {
            id: overlayWindow

            readonly property string screenName: screen ? screen.name : ""
            readonly property real dpr: (Screen.devicePixelRatio && Screen.devicePixelRatio > 0)
                ? Screen.devicePixelRatio
                : 1.0
            // Global (layout) offset of this output: grim captures every output in one image
            readonly property real scrX: screen ? screen.x : 0
            readonly property real scrY: screen ? screen.y : 0
            readonly property bool isWindowMode: CaptureService.mode === "window"

            // Area drag selection state
            property bool dragging: false
            property real startX: 0
            property real startY: 0
            property real curX: 0
            property real curY: 0

            // Hovered window state (in window mode)
            property var hoveredWindow: null

            readonly property bool hasSelection: isWindowMode
                ? Boolean(hoveredWindow)
                : (dragging && selW >= 8 && selH >= 8)

            readonly property real selX: isWindowMode
                ? (hoveredWindow ? hoveredWindow.x - scrX : 0)
                : Math.min(startX, curX)
            readonly property real selY: isWindowMode
                ? (hoveredWindow ? hoveredWindow.y - scrY : 0)
                : Math.min(startY, curY)
            readonly property real selW: isWindowMode
                ? (hoveredWindow ? hoveredWindow.w : 0)
                : Math.abs(curX - startX)
            readonly property real selH: isWindowMode
                ? (hoveredWindow ? hoveredWindow.h : 0)
                : Math.abs(curY - startY)

            function findWindowAt(px, py) {
                const wins = UmbrielService.visibleWindowsForOutput(screenName);
                for (let i = 0; i < wins.length; ++i) {
                    const w = wins[i];
                    const gx = px + scrX;
                    const gy = py + scrY;
                    if (gx >= w.x && gx <= (w.x + w.w) && gy >= w.y && gy <= (w.y + w.h)) {
                        return w;
                    }
                }
                return null;
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            color: "transparent"

            // Dedicated namespace without compositor blur
            WlrLayershell.namespace: "kj-capture-overlay"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Item {
                focus: true
                Keys.onEscapePressed: CaptureService.cancelOverlay()
            }

            // Frozen pre-captured frame underneath the matte veil
            Image {
                anchors.fill: parent
                source: "file://" + CaptureService.frozenImagePath
                // Show only this output's part of the multi-output capture
                sourceClipRect: Qt.rect(overlayWindow.scrX * overlayWindow.dpr, overlayWindow.scrY * overlayWindow.dpr,
                                        overlayWindow.width * overlayWindow.dpr, overlayWindow.height * overlayWindow.dpr)
                fillMode: Image.Stretch
                cache: false
                smooth: false
            }

            // Full veil when no active selection
            Rectangle {
                visible: !overlayWindow.hasSelection
                anchors.fill: parent
                color: Theme.captureVeil
            }

            // 4-quadrant matte veil revealing the un-veiled sharp selection
            Rectangle {
                visible: overlayWindow.hasSelection
                x: 0
                y: 0
                width: parent.width
                height: Math.max(0, overlayWindow.selY)
                color: Theme.captureVeil
            }
            Rectangle {
                visible: overlayWindow.hasSelection
                x: 0
                y: overlayWindow.selY + overlayWindow.selH
                width: parent.width
                height: Math.max(0, parent.height - (overlayWindow.selY + overlayWindow.selH))
                color: Theme.captureVeil
            }
            Rectangle {
                visible: overlayWindow.hasSelection
                x: 0
                y: overlayWindow.selY
                width: Math.max(0, overlayWindow.selX)
                height: Math.max(0, overlayWindow.selH)
                color: Theme.captureVeil
            }
            Rectangle {
                visible: overlayWindow.hasSelection
                x: overlayWindow.selX + overlayWindow.selW
                y: overlayWindow.selY
                width: Math.max(0, parent.width - (overlayWindow.selX + overlayWindow.selW))
                height: Math.max(0, overlayWindow.selH)
                color: Theme.captureVeil
            }

            // Crisp 1px selection frame
            Rectangle {
                visible: overlayWindow.hasSelection
                x: overlayWindow.selX
                y: overlayWindow.selY
                width: overlayWindow.selW
                height: overlayWindow.selH
                color: "transparent"
                border.width: Theme.borderWidth
                border.color: Theme.gray50
            }

            // Live dimensions / window title micro-pill (10px radius, tnum)
            Rectangle {
                visible: overlayWindow.hasSelection
                height: 26
                implicitWidth: dimText.implicitWidth + Theme.space4
                radius: Theme.radiusRailModule
                color: Theme.surfaceFrosted
                border.width: Theme.borderWidth
                border.color: Theme.borderFrosted
                x: Math.max(Theme.space2, Math.min(parent.width - width - Theme.space2, overlayWindow.selX))
                y: (overlayWindow.selY >= 34)
                    ? (overlayWindow.selY - 34)
                    : (overlayWindow.selY + Theme.space2)

                UiText {
                    id: dimText
                    anchors.centerIn: parent
                    role: "body"
                    tabular: true
                    text: {
                        const dims = Math.round(overlayWindow.selW * overlayWindow.dpr)
                            + " × "
                            + Math.round(overlayWindow.selH * overlayWindow.dpr);
                        if (overlayWindow.isWindowMode && overlayWindow.hoveredWindow && overlayWindow.hoveredWindow.appName) {
                            return overlayWindow.hoveredWindow.appName + " · " + dims;
                        }
                        return dims;
                    }
                    color: Theme.textPrimary
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.CrossCursor

                onPressed: function(mouse) {
                    if (mouse.button === Qt.RightButton) {
                        CaptureService.cancelOverlay();
                        return;
                    }
                    if (overlayWindow.isWindowMode) {
                        const target = overlayWindow.findWindowAt(mouse.x, mouse.y);
                        if (target) {
                            CaptureService.confirmCrop(
                                target.x * overlayWindow.dpr,
                                target.y * overlayWindow.dpr,
                                target.w * overlayWindow.dpr,
                                target.h * overlayWindow.dpr
                            );
                        }
                        return;
                    }
                    overlayWindow.dragging = true;
                    overlayWindow.startX = mouse.x;
                    overlayWindow.startY = mouse.y;
                    overlayWindow.curX = mouse.x;
                    overlayWindow.curY = mouse.y;
                }

                onPositionChanged: function(mouse) {
                    if (overlayWindow.isWindowMode) {
                        overlayWindow.hoveredWindow = overlayWindow.findWindowAt(mouse.x, mouse.y);
                    } else if (overlayWindow.dragging) {
                        overlayWindow.curX = mouse.x;
                        overlayWindow.curY = mouse.y;
                    }
                }

                onReleased: function(mouse) {
                    if (mouse.button === Qt.RightButton || overlayWindow.isWindowMode) {
                        return;
                    }
                    if (overlayWindow.dragging) {
                        overlayWindow.dragging = false;
                        const rw = overlayWindow.selW;
                        const rh = overlayWindow.selH;
                        if (rw >= 8 && rh >= 8) {
                            CaptureService.confirmCrop(
                                (overlayWindow.selX + overlayWindow.scrX) * overlayWindow.dpr,
                                (overlayWindow.selY + overlayWindow.scrY) * overlayWindow.dpr,
                                rw * overlayWindow.dpr,
                                rh * overlayWindow.dpr
                            );
                        }
                    }
                }
            }
        }
    }
}
