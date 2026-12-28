import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: wallpaperWindow
        required property var modelData

        readonly property real dpr: (Screen.devicePixelRatio && Screen.devicePixelRatio > 0)
            ? Screen.devicePixelRatio
            : 1.0
        readonly property url targetWallpaper: Theme.wallpaper
        property url displayedWallpaper: Theme.wallpaper
        property url outgoingWallpaper: ""

        onTargetWallpaperChanged: {
            if (targetWallpaper === displayedWallpaper) {
                return;
            }
            if (!Theme.motionEnabled) {
                fadeOutAnim.stop();
                outgoingWallpaper = "";
                displayedWallpaper = targetWallpaper;
                return;
            }
            fadeOutAnim.stop();
            outgoingWallpaper = displayedWallpaper;
            outgoingImg.opacity = 1.0;
            displayedWallpaper = targetWallpaper;
        }

        screen: modelData

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        exclusionMode: ExclusionMode.Ignore
        color: Theme.canvasBg

        WlrLayershell.namespace: "kj-wallpaper"
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        // Active wallpaper layer (decodes asynchronously off the UI thread)
        Image {
            id: currentImg
            anchors.fill: parent
            source: wallpaperWindow.displayedWallpaper
            sourceSize: (width > 0 && height > 0)
                ? Qt.size(Math.round(width * wallpaperWindow.dpr), Math.round(height * wallpaperWindow.dpr))
                : Qt.size(0, 0)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            mipmap: false

            onStatusChanged: {
                if (status === Image.Ready && wallpaperWindow.outgoingWallpaper !== "") {
                    fadeOutAnim.restart();
                }
                // A custom wallpaper that was moved or deleted falls back to the bundled default
                if (status === Image.Error && Theme.customWallpaper.length > 0) {
                    Theme.customWallpaperBroken = true;
                }
            }
        }

        // Ephemeral outgoing wallpaper layer (fades smoothly on GPU and releases texture onFinished)
        Image {
            id: outgoingImg
            anchors.fill: parent
            visible: wallpaperWindow.outgoingWallpaper !== ""
            source: wallpaperWindow.outgoingWallpaper
            sourceSize: (width > 0 && height > 0)
                ? Qt.size(Math.round(width * wallpaperWindow.dpr), Math.round(height * wallpaperWindow.dpr))
                : Qt.size(0, 0)
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
            smooth: true
            mipmap: false
            opacity: 1.0

            NumberAnimation {
                id: fadeOutAnim
                target: outgoingImg
                property: "opacity"
                from: 1.0
                to: 0.0
                duration: Theme.motionLevel === "off"
                    ? 0
                    : (Theme.motionLevel === "reduced" ? 180 : 300)
                easing.type: Easing.OutCubic
                onFinished: {
                    wallpaperWindow.outgoingWallpaper = "";
                    outgoingImg.opacity = 1.0;
                }
            }
        }
    }
}
