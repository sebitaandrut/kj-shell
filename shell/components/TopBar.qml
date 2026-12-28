import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../theme"
import "../i18n"
import "../services"
import "ui"

// 3-Island Floating Ceramic TopBar (Left: Workspaces/Windows · Center: Clock/Weather/Bell · Right: Tray/Status/Theme/kj)
PanelWindow {
    id: barWindow

    readonly property string screenName: screen ? screen.name : ""
    readonly property real dpr: (Screen.devicePixelRatio && Screen.devicePixelRatio > 0)
        ? Screen.devicePixelRatio
        : 1.0
    readonly property var workspaceWindows: UmbrielService.workspaceWindowsForOutput(screenName)

    readonly property var trayItems: (SystemTray.items && SystemTray.items.values)
        ? SystemTray.items.values
        : []
    readonly property int trayLimit: SettingsService.trayVisibleLimit
    readonly property var visibleTrayItems: trayItems.slice(0, trayLimit)
    readonly property var overflowTrayItems: trayItems.length > trayLimit ? trayItems.slice(trayLimit) : []

    readonly property bool networkConnected: NetworkService.connectionType === "ethernet" || NetworkService.connectionType === "wifi"
    readonly property string networkIconName: {
        if (NetworkService.connectionType === "ethernet") {
            return "network";
        }
        if (NetworkService.connectionType === "wifi") {
            return "wifi";
        }
        return "wifi-off";
    }

    onOverflowTrayItemsChanged: {
        if (overflowTrayItems.length === 0) {
            ControlCenterService.trayOverflowOpen = false;
        }
    }

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: Theme.barTopMargin
    }

    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: "transparent"

    // Click-through everywhere outside the 3 independent ceramic islands
    mask: Region {
        regions: [
            Region { item: leftIsland },
            Region { item: centerIsland },
            Region { item: rightIsland }
        ]
    }

    WlrLayershell.namespace: "kj-bar"
    WlrLayershell.layer: WlrLayer.Top

    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    // ========================================================================
    // ISLAND 1 — LEFT: Workspaces, Scroll<->Floating Toggle & Full Window Strip
    // ========================================================================
    Rectangle {
        id: leftIsland
        // Mathematical guard: Island 1 can NEVER collide with Island 2 (16px safety gap)
        readonly property real maxAvailableWidth: Math.max(
            220,
            Math.floor((barWindow.width - centerIsland.width) / 2) - Theme.barSideMargin - 16
        )

        anchors.left: parent.left
        anchors.leftMargin: Theme.barSideMargin
        anchors.top: parent.top
        height: Theme.barHeight
        width: Math.ceil(Math.min(maxAvailableWidth, leftRow.implicitWidth + (Theme.barRailPadding * 2)))
        radius: Theme.radiusRail
        color: Theme.barRailBg
        antialiasing: true

        CrispBorder {
            radius: Theme.radiusRail
            borderWidth: Theme.borderWidth
            borderColor: Theme.borderFrosted
            z: 20
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
        }

        function syncLeftBounds() {
            ControlCenterService.barBandY = Theme.barTopMargin;
            ControlCenterService.barBandH = height;
            ControlCenterService.leftIslandX = x;
            ControlCenterService.leftIslandW = width;
        }
        Component.onCompleted: Qt.callLater(syncLeftBounds)
        onXChanged: syncLeftBounds()
        onWidthChanged: syncLeftBounds()

        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.leftMargin: Theme.barRailPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.bentoSpacing

            // Workspaces + Scroll<->Floating toggle ([ 1 2 │ ⊞ ])
            Rectangle {
                id: wsModule
                height: Theme.barModuleHeight
                implicitWidth: wsBlockRow.implicitWidth + (Theme.barModuleInnerPad * 2)
                radius: Theme.radiusRailModule
                color: Theme.railModuleBg
                border.width: Theme.borderWidth
                border.color: Theme.railModuleBorder

                readonly property var wsModel: UmbrielService.workspacesForOutput(barWindow.screenName)
                readonly property int focusedWsIndex: {
                    for (let i = 0; i < wsModel.length; ++i) {
                        if (wsModel[i] && wsModel[i].focused) {
                            return i;
                        }
                    }
                    return -1;
                }
                readonly property Item focusedWsItem: (focusedWsIndex >= 0 && focusedWsIndex < workspaceRepeater.count)
                    ? workspaceRepeater.itemAt(focusedWsIndex)
                    : null

                Row {
                    id: wsBlockRow
                    anchors.centerIn: parent
                    spacing: 4

                    Item {
                        visible: workspaceRepeater.count > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: wsRow.implicitWidth
                        height: Theme.barControlHeight

                        Rectangle {
                            id: activeWsPill
                            property bool ready: false
                            visible: Boolean(wsModule.focusedWsItem)
                            height: Theme.barControlHeight
                            radius: Theme.radiusRailControl
                            color: Theme.surfaceActive
                            x: wsModule.focusedWsItem ? wsModule.focusedWsItem.x : 0
                            width: wsModule.focusedWsItem ? wsModule.focusedWsItem.width : Theme.barControlHeight

                            Behavior on x {
                                enabled: activeWsPill.ready && Theme.motionEnabled
                                NumberAnimation {
                                    duration: Theme.animPillSlide
                                    easing.type: Theme.motionLevel === "spring" ? Easing.OutBack : Easing.OutCubic
                                    easing.overshoot: 0.45
                                }
                            }

                            Behavior on width {
                                enabled: activeWsPill.ready && Theme.motionEnabled
                                NumberAnimation {
                                    duration: Theme.animPillSlide
                                    easing.type: Theme.motionLevel === "spring" ? Easing.OutBack : Easing.OutCubic
                                    easing.overshoot: 0.45
                                }
                            }

                            Component.onCompleted: {
                                Qt.callLater(function() {
                                    activeWsPill.ready = true;
                                });
                            }
                        }

                        Row {
                            id: wsRow
                            anchors.fill: parent
                            spacing: 3

                            Repeater {
                                id: workspaceRepeater
                                model: wsModule.wsModel

                                delegate: Rectangle {
                                    id: wsButton
                                    required property var modelData

                                    readonly property bool isFocused: Boolean(modelData && modelData.focused)
                                    readonly property bool isOccupied: Boolean(modelData && modelData.occupied)

                                    height: Theme.barControlHeight
                                    implicitWidth: Math.max(Theme.barControlHeight, wsLabel.implicitWidth + 10)
                                    radius: Theme.radiusRailControl
                                    color: isFocused
                                        ? "transparent"
                                        : (isOccupied ? Theme.surfaceSecondary : "transparent")

                                    StateOverlay {
                                        hovered: !wsButton.isFocused && wsMouseArea.containsMouse
                                        pressed: !wsButton.isFocused && wsMouseArea.pressed
                                    }

                                    UiText {
                                        id: wsLabel
                                        anchors.centerIn: parent
                                        role: "body"
                                        tabular: true
                                        text: wsButton.modelData ? (wsButton.modelData.name || String(wsButton.modelData.index)) : ""
                                        color: wsButton.isFocused
                                            ? Theme.textOnActive
                                            : (wsButton.isOccupied ? Theme.textPrimary : Theme.textMuted)
                                        font.weight: wsButton.isFocused ? Font.DemiBold : Font.Medium
                                    }

                                    MouseArea {
                                        id: wsMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ControlCenterService.hide();
                                            if (wsButton.modelData && wsButton.modelData.index !== undefined) {
                                                UmbrielService.switchToIndex(wsButton.modelData.index);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Full Open Windows Strip with 3-tier progressive auto-adjustment + horizontal overflow Flickable
            Flickable {
                id: windowStripHost
                visible: SettingsService.showActiveWindow && barWindow.workspaceWindows.length > 0
                anchors.verticalCenter: parent.verticalCenter
                height: Theme.barModuleHeight
                width: Math.min(contentWidth, availableWindowsWidth)
                contentWidth: windowStripRow.implicitWidth
                contentHeight: height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick

                readonly property real availableWindowsWidth: Math.max(
                    64,
                    leftIsland.maxAvailableWidth - wsModule.implicitWidth - (Theme.barRailPadding * 2) - Theme.bentoSpacing
                )
                readonly property int winCount: barWindow.workspaceWindows.length
                readonly property int focusedWinIdx: {
                    const list = barWindow.workspaceWindows;
                    for (let i = 0; i < list.length; ++i) {
                        if (list[i] && list[i].focused && !list[i].minimized) {
                            return i;
                        }
                    }
                    return -1;
                }
                readonly property bool hasFocused: focusedWinIdx >= 0
                readonly property int inactiveCount: Math.max(0, winCount - (hasFocused ? 1 : 0))
                readonly property real totalGaps: Math.max(0, winCount - 1) * 4

                // Uniform natural cap in Tier 1 so clicking between windows never resizes pills or cuts the slide animation
                readonly property real activeNaturalCap: 212
                readonly property real inactiveNaturalCap: 212
                readonly property real inactiveMinReadable: 96
                readonly property real compactIconWidth: 30

                // 3-tier progressive compression budget
                readonly property real tier2ActiveBudget: Math.min(
                    activeNaturalCap,
                    Math.max(132, Math.floor(availableWindowsWidth * 0.42))
                )
                readonly property real tier2InactiveEach: inactiveCount > 0
                    ? Math.floor((availableWindowsWidth - (hasFocused ? tier2ActiveBudget : 0) - totalGaps) / inactiveCount)
                    : inactiveNaturalCap

                readonly property int compressionTier: {
                    const naturalSum = (hasFocused ? activeNaturalCap : 0) + (inactiveCount * inactiveNaturalCap) + totalGaps;
                    if (naturalSum <= availableWindowsWidth) {
                        return 1; // Roomy: full App + Title on every pill
                    }
                    if (tier2InactiveEach >= inactiveMinReadable) {
                        return 2; // Medium: prioritize active pill, elide inactive titles first
                    }
                    return 3; // High density: inactive pills collapse to icon-only (30px), active stays expanded
                }

                readonly property bool compactInactive: compressionTier === 3
                readonly property real activeMaxWidth: {
                    if (compressionTier === 1) return activeNaturalCap;
                    if (compressionTier === 2) return tier2ActiveBudget;
                    const remForActive = availableWindowsWidth - (inactiveCount * (compactIconWidth + 4));
                    return Math.min(activeNaturalCap, Math.max(116, remForActive));
                }
                readonly property real inactiveMaxWidth: {
                    if (compressionTier === 1) return inactiveNaturalCap;
                    if (compressionTier === 2) return Math.max(inactiveMinReadable, tier2InactiveEach);
                    return compactIconWidth;
                }

                readonly property Item focusedWinItem: (focusedWinIdx >= 0 && focusedWinIdx < winStripRepeater.count)
                    ? winStripRepeater.itemAt(focusedWinIdx)
                    : null

                function ensureFocusedVisible() {
                    if (!focusedWinItem || contentWidth <= width) {
                        contentX = 0;
                        return;
                    }
                    const leftEdge = focusedWinItem.x;
                    const rightEdge = focusedWinItem.x + focusedWinItem.width;
                    const maxScroll = Math.max(0, contentWidth - width);
                    if (leftEdge < contentX) {
                        contentX = Math.max(0, leftEdge - 4);
                    } else if (rightEdge > contentX + width) {
                        contentX = Math.min(maxScroll, rightEdge - width + 4);
                    }
                }

                onFocusedWinItemChanged: Qt.callLater(ensureFocusedVisible)
                onWidthChanged: Qt.callLater(ensureFocusedVisible)
                onContentWidthChanged: Qt.callLater(ensureFocusedVisible)

                Behavior on contentX {
                    NumberAnimation { duration: Theme.motionEnabled ? 140 : 0; easing.type: Easing.OutCubic }
                }

                // Translate vertical wheel into horizontal strip scrolling when overflowing
                WheelHandler {
                    enabled: windowStripHost.contentWidth > windowStripHost.width
                    onWheel: function(event) {
                        const delta = event.angleDelta.y !== 0 ? -event.angleDelta.y : -event.angleDelta.x;
                        const maxScroll = Math.max(0, windowStripHost.contentWidth - windowStripHost.width);
                        windowStripHost.contentX = Math.max(0, Math.min(maxScroll, windowStripHost.contentX + Math.round(delta * 0.6)));
                    }
                }

                readonly property var workspaceWindowIds: {
                    const list = barWindow.workspaceWindows;
                    const ids = [];
                    for (let i = 0; i < list.length; ++i) {
                        if (list[i] && list[i].id) {
                            ids.push(list[i].id);
                        }
                    }
                    return ids;
                }
                property var stableWindowIds: []

                onWorkspaceWindowIdsChanged: {
                    const next = workspaceWindowIds;
                    const prev = stableWindowIds;
                    let same = next.length === prev.length;
                    if (same) {
                        for (let i = 0; i < next.length; ++i) {
                            if (next[i] !== prev[i]) {
                                same = false;
                                break;
                            }
                        }
                    }
                    if (!same) {
                        // Snap activeWinPill across open/close + compositor focus handoff (~35ms)
                        // so it never drags across the clipped right edge or bounces from x = 0
                        activeWinPill.ready = false;
                        stableWindowIds = next;
                        activeWinSnapTimer.restart();
                    }
                }

                // One-shot settle timer (0% idle CPU) to re-enable focus-slide after window list mutations
                Timer {
                    id: activeWinSnapTimer
                    interval: 60
                    repeat: false
                    onTriggered: {
                        if (activeWinPill.visible) {
                            activeWinPill.ready = true;
                        }
                    }
                }

                // Sliding active window indicator pill (lives inside Flickable viewport -> always aligned across all 3 tiers)
                Rectangle {
                    id: activeWinPill
                    property bool ready: false
                    visible: Boolean(windowStripHost.focusedWinItem)
                    height: Theme.barModuleHeight
                    radius: Theme.radiusRailModule
                    color: Theme.barActiveBg
                    border.width: Theme.borderWidth
                    border.color: Theme.barActiveBorder
                    x: windowStripHost.focusedWinItem ? windowStripHost.focusedWinItem.x : 0
                    width: windowStripHost.focusedWinItem ? windowStripHost.focusedWinItem.width : 0
                    z: 1

                    onVisibleChanged: {
                        if (!visible) {
                            ready = false;
                        } else if (!ready && !activeWinSnapTimer.running) {
                            activeWinSnapTimer.restart();
                        }
                    }

                    Behavior on x {
                        enabled: activeWinPill.ready && Theme.motionEnabled
                        NumberAnimation {
                            duration: Theme.animPillSlide
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on width {
                        enabled: activeWinPill.ready && Theme.motionEnabled
                        NumberAnimation {
                            duration: Theme.animPillSlide
                            easing.type: Easing.OutCubic
                        }
                    }

                    Component.onCompleted: {
                        Qt.callLater(function() {
                            activeWinPill.ready = true;
                        });
                    }
                }

                Row {
                    id: windowStripRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    z: 2

                    Repeater {
                        id: winStripRepeater
                        model: windowStripHost.stableWindowIds

                        delegate: Rectangle {
                            id: winPill
                            required property string modelData
                            readonly property var winData: UmbrielService.allWindowsById[modelData] || null

                            readonly property bool isMinimized: Boolean(winData && winData.minimized)
                            readonly property bool isFocused: Boolean(winData && winData.focused) && !isMinimized
                            readonly property bool isCompactIconOnly: !isFocused && windowStripHost.compactInactive
                            readonly property string appLabel: winData
                                ? (winData.appName || winData.title || "")
                                : ""
                            readonly property string rawTitle: winData ? (winData.title || "") : ""
                            readonly property bool hasDistinctTitle: rawTitle.length > 0
                                && rawTitle.toLowerCase() !== appLabel.toLowerCase()
                            readonly property real maxCap: isFocused
                                ? windowStripHost.activeMaxWidth
                                : windowStripHost.inactiveMaxWidth
                            readonly property real textBudget: Math.max(0, maxCap - 36 - (isMinimized ? 16 : 0))
                            readonly property real naturalTextWidth: textBudget > 16
                                ? (pillAppLabel.implicitWidth + (hasDistinctTitle ? (14 + pillTitleLabel.implicitWidth) : 0))
                                : 0
                            readonly property real renderTextBudget: Math.max(
                                0,
                                width - 29 - (isMinimized ? 18 : 0) - ((isHovered && !isCompactIconOnly) ? 24 : 7)
                            )

                            height: Theme.barModuleHeight
                            implicitWidth: isCompactIconOnly
                                ? windowStripHost.compactIconWidth
                                : Math.ceil(Math.min(maxCap, (textBudget > 16 ? (36 + Math.min(naturalTextWidth, textBudget)) : 30) + (isMinimized ? 18 : 0)))
                            radius: Theme.radiusRailModule
                            // Transparent fill on inactive pills keeps sliding activeWinPill (z: 1) visible across siblings with zero blink
                            color: isMinimized ? Theme.surfaceSecondary : "transparent"
                            border.width: isFocused ? 0 : Theme.borderWidth
                            border.color: Theme.railModuleBorder
                            opacity: isMinimized ? 0.52 : 1.0
                            clip: true

                            Behavior on opacity {
                                enabled: Theme.motionEnabled
                                NumberAnimation {
                                    duration: Math.round(260 * Theme.motionScale)
                                    easing.type: Easing.OutCubic
                                }
                            }

                            property bool _minPulseReady: false
                            Component.onCompleted: _minPulseReady = true
                            onIsMinimizedChanged: {
                                if (!_minPulseReady || !Theme.motionEnabled) {
                                    return;
                                }
                                if (isMinimized) {
                                    restoreGlintAnim.stop();
                                    restoreGlintBorder.opacity = 0.0;
                                } else {
                                    restoreGlintAnim.restart();
                                }
                            }

                            // Option A (Ceramic Ink): calm Coral border glint on restore (zero bounce, zero transparent-color flash)
                            Rectangle {
                                id: restoreGlintBorder
                                anchors.fill: parent
                                radius: parent.radius
                                color: "transparent"
                                border.width: 1.5
                                border.color: Theme.accent
                                opacity: 0.0
                                z: 8

                                SequentialAnimation {
                                    id: restoreGlintAnim
                                    NumberAnimation {
                                        target: restoreGlintBorder
                                        property: "opacity"
                                        from: 0.0
                                        to: 0.85
                                        duration: Math.max(60, Math.round(120 * Theme.motionScale))
                                        easing.type: Easing.OutCubic
                                    }
                                    PauseAnimation {
                                        duration: Math.max(30, Math.round(80 * Theme.motionScale))
                                    }
                                    NumberAnimation {
                                        target: restoreGlintBorder
                                        property: "opacity"
                                        from: 0.85
                                        to: 0.0
                                        duration: Math.max(140, Math.round(340 * Theme.motionScale))
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            readonly property bool isHovered: winPillMouse.containsMouse || winCloseMouse.containsMouse

                            MouseArea {
                                id: winPillMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    ControlCenterService.hide();
                                    if (!winPill.winData || !winPill.winData.id) {
                                        return;
                                    }
                                    if (mouse.button === Qt.MiddleButton) {
                                        UmbrielService.closeWindow(winPill.winData.id);
                                        return;
                                    }
                                    if (winPill.isMinimized) {
                                        UmbrielService.restoreWindow(winPill.winData.id);
                                    } else if (winPill.isFocused) {
                                        UmbrielService.minimizeWindow(winPill.winData.id);
                                    } else {
                                        UmbrielService.focusWindow(winPill.winData.id);
                                    }
                                }
                            }

                            // Clips text cleanly left of the hover close button without changing winPill.implicitWidth or painting a fake backdrop
                            Item {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.right: parent.right
                                anchors.rightMargin: (winPill.isHovered && !winPill.isCompactIconOnly) ? 24 : 0
                                clip: true

                                Row {
                                    id: winPillRow
                                    anchors.centerIn: winPill.isCompactIconOnly ? parent : undefined
                                    anchors.left: winPill.isCompactIconOnly ? undefined : parent.left
                                    anchors.leftMargin: winPill.isCompactIconOnly ? 0 : 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: winPill.isCompactIconOnly ? 0 : 6

                                // App .desktop icon (Lucide fallback only)
                                Item {
                                    width: 16
                                    height: 16
                                    anchors.verticalCenter: parent.verticalCenter

                                    Image {
                                        id: pillAppIcon
                                        anchors.fill: parent
                                        visible: Boolean(winPill.winData && winPill.winData.iconPath) && status === Image.Ready
                                        source: (winPill.winData && winPill.winData.iconPath) ? winPill.winData.iconPath : ""
                                        sourceSize: Qt.size(Math.round(16 * barWindow.dpr), Math.round(16 * barWindow.dpr))
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: false
                                    }

                                    Icon {
                                        anchors.centerIn: parent
                                        visible: !pillAppIcon.visible
                                        name: (winPill.winData && winPill.winData.svgIcon)
                                            ? winPill.winData.svgIcon
                                            : "layout-grid"
                                        size: 16
                                        color: winPill.isFocused
                                            ? Theme.textOnActive
                                            : (winPill.isMinimized ? Theme.textMuted : Theme.textPrimary)
                                    }
                                }

                                // App name (DemiBold) + distinct window title (elides cleanly with '...' left of hover close button)
                                Row {
                                    id: winTextRow
                                    visible: !winPill.isCompactIconOnly && winPill.renderTextBudget > 16
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4
                                    width: Math.min(implicitWidth, winPill.renderTextBudget)
                                    clip: true

                                    UiText {
                                        id: pillAppLabel
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(
                                            implicitWidth,
                                            winPill.hasDistinctTitle && winPill.renderTextBudget > 90
                                                ? Math.min(104, winPill.renderTextBudget * 0.56)
                                                : winPill.renderTextBudget
                                        )
                                        role: "title"
                                        font.weight: Font.DemiBold
                                        text: winPill.appLabel
                                        color: winPill.isFocused
                                            ? Theme.textOnActive
                                            : (winPill.isMinimized ? Theme.textMuted : Theme.textPrimary)
                                        elide: Text.ElideRight

                                        Behavior on color {
                                            ColorAnimation { duration: Theme.motionEnabled ? 120 : 0; easing.type: Easing.OutCubic }
                                        }
                                    }

                                    UiText {
                                        visible: winPill.hasDistinctTitle && (winPill.renderTextBudget - pillAppLabel.width) > 28
                                        anchors.verticalCenter: parent.verticalCenter
                                        role: "body"
                                        text: "·"
                                        color: winPill.isFocused ? Theme.textOnActiveMuted : Theme.textMuted
                                    }

                                    UiText {
                                        id: pillTitleLabel
                                        visible: winPill.hasDistinctTitle && (winPill.renderTextBudget - pillAppLabel.width) > 28
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(implicitWidth, Math.max(0, winPill.renderTextBudget - pillAppLabel.width - 14))
                                        role: "body"
                                        font.weight: Font.Normal
                                        text: winPill.rawTitle
                                        color: winPill.isFocused
                                            ? Theme.textOnActiveMuted
                                            : (winPill.isMinimized ? Theme.textMuted : Theme.textSecondary)
                                        elide: Text.ElideRight

                                        Behavior on color {
                                            ColorAnimation { duration: Theme.motionEnabled ? 120 : 0; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                // Clean inline minimized badge (zero collision with text descenders)
                                Icon {
                                    visible: winPill.isMinimized && !winPill.isCompactIconOnly
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "minus"
                                    size: 12
                                    color: Theme.textMuted
                                }
                                }
                            }

                            // Hover-revealed lateral close button (pure transparent overlay; zero backdrop seam or color mismatch)
                            Item {
                                id: winCloseOverlay
                                visible: !winPill.isCompactIconOnly
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.margins: 1
                                width: 24
                                z: 5
                                opacity: winPill.isHovered ? 1.0 : 0.0
                                enabled: winPill.isHovered

                                Behavior on opacity {
                                    enabled: Theme.motionEnabled
                                    NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                                }

                                Rectangle {
                                    id: winCloseBtn
                                    anchors.right: parent.right
                                    anchors.rightMargin: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 18
                                    height: 18
                                    radius: 5
                                    color: winCloseMouse.containsMouse ? Theme.accentSubtle : "transparent"
                                    scale: winCloseMouse.pressed ? 0.88 : (winPill.isHovered ? 1.0 : 0.85)

                                    Behavior on color {
                                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }
                                    Behavior on scale {
                                        enabled: Theme.motionEnabled
                                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                                    }

                                    Icon {
                                        anchors.centerIn: parent
                                        name: "x"
                                        size: 11
                                        color: winCloseMouse.containsMouse
                                            ? Theme.accent
                                            : (winPill.isFocused ? Theme.textOnActiveMuted : Theme.textSecondary)
                                    }

                                    MouseArea {
                                        id: winCloseMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ControlCenterService.hide();
                                            if (winPill.winData && winPill.winData.id) {
                                                UmbrielService.closeWindow(winPill.winData.id);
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

    // ========================================================================
    // ISLAND 2 — EXACT CENTER: Clock, Weather & Notification Bell
    // ========================================================================
    Rectangle {
        id: centerIsland
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        height: Theme.barHeight
        width: Math.ceil(centerBlock.implicitWidth + (Theme.barRailPadding * 2))
        radius: Theme.radiusRail
        color: Theme.barRailBg
        antialiasing: true

        CrispBorder {
            radius: Theme.radiusRail
            borderWidth: Theme.borderWidth
            borderColor: Theme.borderFrosted
            z: 20
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
        }

        function syncCenterAnchors() {
            ControlCenterService.centerIslandX = x;
            ControlCenterService.centerIslandW = width;
            NotificationService.barWidth = width;
            if (!bellButton) {
                return;
            }
            const pt = bellButton.mapToItem(null, bellButton.width / 2, bellButton.height / 2);
            NotificationService.bellAnchorX = pt.x;
            NotificationService.bellAnchorY = Theme.barTopMargin + pt.y;
        }

        Component.onCompleted: Qt.callLater(syncCenterAnchors)
        onXChanged: syncCenterAnchors()
        onWidthChanged: syncCenterAnchors()

        Rectangle {
            id: centerBlock
            anchors.centerIn: parent
            height: Theme.barModuleHeight
            implicitWidth: centerRow.implicitWidth + (Theme.barModuleInnerPad * 2) + 3
            radius: Theme.radiusRailModule
            color: Theme.railModuleBg
            border.width: Theme.borderWidth
            border.color: Theme.railModuleBorder

            Behavior on color {
                ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
            }

            Row {
                id: centerRow
                anchors.centerIn: parent
                spacing: 4

                // Zone 1: Permanent Date + Clock + Weather -> WeatherPopover (centered under Island 2)
                Rectangle {
                    id: clockZone
                    readonly property bool isWeatherOpen: ControlCenterService.activePopover === "weather"

                    height: Theme.barControlHeight
                    implicitWidth: clockRow.implicitWidth + 14
                    radius: Theme.radiusRailControl
                    color: isWeatherOpen ? Theme.barActiveBg : "transparent"
                    border.width: isWeatherOpen ? Theme.borderWidth : 0
                    border.color: Theme.barActiveBorder

                    StateOverlay {
                        hovered: clockMouse.containsMouse
                        pressed: clockMouse.pressed
                        activeSurface: clockZone.isWeatherOpen
                    }

                    Row {
                        id: clockRow
                        anchors.centerIn: parent
                        spacing: 0

                        UiText {
                            id: shortDateText
                            anchors.verticalCenter: parent.verticalCenter
                            rightPadding: 6
                            role: "title"
                            font.weight: Font.Normal
                            text: Strings.formatShortDate(systemClock.date) + " ·"
                            color: clockZone.isWeatherOpen ? Theme.textOnActiveMuted : Theme.textSecondary
                        }

                        UiText {
                            anchors.verticalCenter: parent.verticalCenter
                            role: "title"
                            tabular: true
                            font.weight: Font.DemiBold
                            text: Strings.formatTime(systemClock.date, SettingsService.clock24h)
                            color: clockZone.isWeatherOpen ? Theme.textOnActive : Theme.textPrimary
                        }

                        Row {
                            visible: WeatherService.hasData
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                leftPadding: 6
                                rightPadding: 6
                                role: "title"
                                text: "·"
                                color: clockZone.isWeatherOpen ? Theme.textOnActiveMuted : Theme.textMuted
                            }

                            WeatherIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                condition: WeatherService.conditionKey
                                iconSize: 16
                                subtle: true
                                backdropColor: clockZone.isWeatherOpen ? Theme.surfaceActive : Theme.railModuleBg
                                animated: Theme.motionLevel !== "off"
                                    && (clockZone.isWeatherOpen || clockMouse.containsMouse)
                            }

                            Item { width: 4; height: 1 }

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "title"
                                font.weight: Font.Medium
                                tabular: true
                                text: WeatherService.displayTemperature + "°"
                                color: clockZone.isWeatherOpen ? Theme.textOnActive : Theme.textPrimary
                            }
                        }
                    }

                    MouseArea {
                        id: clockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.togglePopover("weather")
                    }
                }

                // Smooth lateral-expanding Dynamic Media Pill (Coral equalizer + seamless marquee; 0% idle CPU)
                Item {
                    id: mediaSlot
                    readonly property bool active: MprisService.hasPlayer && MprisService.displayTitle.length > 0
                    readonly property bool isMediaOpen: ControlCenterService.activePopover === "media"
                    readonly property real targetW: mediaInnerRow.implicitWidth
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.barControlHeight
                    width: active ? targetW : 0
                    opacity: active ? 1.0 : 0.0
                    visible: width > 0.5 || active
                    clip: true

                    Behavior on width {
                        enabled: Theme.motionEnabled
                        NumberAnimation {
                            duration: Math.round(200 * Theme.motionScale)
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on opacity {
                        enabled: Theme.motionEnabled
                        NumberAnimation {
                            duration: Math.round(150 * Theme.motionScale)
                            easing.type: Easing.OutCubic
                        }
                    }

                    Row {
                        id: mediaInnerRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1
                            height: 12
                            color: Theme.borderHairline
                        }

                        Rectangle {
                            id: mediaPill
                            anchors.verticalCenter: parent.verticalCenter
                            height: Theme.barControlHeight
                            implicitWidth: mediaPillRow.implicitWidth + 14
                            radius: Theme.radiusRailControl
                            color: mediaSlot.isMediaOpen ? Theme.accentSubtle : "transparent"
                            border.width: mediaSlot.isMediaOpen ? Theme.borderWidth : 0
                            border.color: Theme.accentBorder

                            StateOverlay {
                                hovered: mediaPillMouse.containsMouse
                                pressed: mediaPillMouse.pressed
                                activeSurface: mediaSlot.isMediaOpen
                            }

                            transformOrigin: Item.Center
                            scale: mediaPillMouse.pressed ? Theme.pressScaleButton : 1.0
                            Behavior on scale {
                                NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                            }

                            Row {
                                id: mediaPillRow
                                anchors.centerIn: parent
                                spacing: 6

                                // 4-bar Coral equalizer (animates ONLY while actively playing)
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1.5
                                    height: 12

                                    Repeater {
                                        model: [
                                            { minH: 3, maxH: 10, dur: 640 },
                                            { minH: 4, maxH: 12, dur: 490 },
                                            { minH: 3, maxH: 11, dur: 730 },
                                            { minH: 3, maxH: 9,  dur: 560 }
                                        ]

                                        delegate: Rectangle {
                                            required property var modelData
                                            width: 2
                                            radius: 1
                                            anchors.bottom: parent.bottom
                                            color: Theme.accent
                                            opacity: MprisService.isPlaying ? 1.0 : 0.55
                                            height: MprisService.isPlaying ? modelData.maxH : 3.5

                                            SequentialAnimation on height {
                                                running: mediaSlot.active && MprisService.isPlaying && Theme.motionEnabled && !LockService.locked
                                                loops: Animation.Infinite
                                                NumberAnimation { from: modelData.minH; to: modelData.maxH; duration: modelData.dur; easing.type: Easing.InOutSine }
                                                NumberAnimation { from: modelData.maxH; to: modelData.minH; duration: modelData.dur; easing.type: Easing.InOutSine }
                                            }
                                        }
                                    }
                                }

                                // Seamless scrolling marquee (only scrolls when title exceeds 124px AND is playing)
                                Item {
                                    id: marqueeViewport
                                    anchors.verticalCenter: parent.verticalCenter
                                    readonly property int maxW: 124
                                    readonly property int gapPx: 28
                                    readonly property real textW: Math.ceil(marqueeLead.implicitWidth)
                                    readonly property bool shouldScroll: mediaSlot.active
                                        && MprisService.isPlaying
                                        && Theme.motionEnabled
                                        && !LockService.locked
                                        && textW > maxW
                                    width: Math.min(maxW, Math.max(24, textW))
                                    height: marqueeLead.implicitHeight
                                    clip: true

                                    Row {
                                        id: marqueeTrack
                                        spacing: marqueeViewport.gapPx
                                        property real scrollX: 0
                                        transform: Translate { x: marqueeTrack.scrollX }

                                        Connections {
                                            target: MprisService
                                            function onDisplayTitleChanged() {
                                                marqueeTrack.scrollX = 0;
                                                if (marqueeViewport.shouldScroll) {
                                                    marqueeAnim.restart();
                                                }
                                            }
                                        }

                                        SequentialAnimation {
                                            id: marqueeAnim
                                            running: marqueeViewport.shouldScroll
                                            loops: Animation.Infinite
                                            onRunningChanged: {
                                                if (!running) {
                                                    marqueeTrack.scrollX = 0;
                                                }
                                            }
                                            PauseAnimation { duration: 2000 }
                                            NumberAnimation {
                                                target: marqueeTrack
                                                property: "scrollX"
                                                from: 0
                                                to: -(marqueeViewport.textW + marqueeViewport.gapPx)
                                                duration: Math.max(2800, Math.round((marqueeViewport.textW + marqueeViewport.gapPx) * 40))
                                                easing.type: Easing.Linear
                                            }
                                        }

                                        UiText {
                                            id: marqueeLead
                                            role: "caption"
                                            font.weight: Font.Medium
                                            renderType: marqueeViewport.shouldScroll ? Text.QtRendering : Theme.fontRenderType
                                            text: MprisService.displayTitle
                                            color: mediaSlot.isMediaOpen ? Theme.accent : Theme.textPrimary
                                        }

                                        UiText {
                                            visible: marqueeViewport.shouldScroll
                                            role: "caption"
                                            font.weight: Font.Medium
                                            renderType: Text.QtRendering
                                            text: MprisService.displayTitle
                                            color: mediaSlot.isMediaOpen ? Theme.accent : Theme.textPrimary
                                        }
                                    }

                                    // Subtle edge fades so marquee glyphs dissolve smoothly instead of hard-clipping
                                    readonly property color fadeEdgeColor: mediaSlot.isMediaOpen
                                        ? Qt.tint(Theme.railModuleBg, Theme.accentSubtle)
                                        : Theme.railModuleBg

                                    Rectangle {
                                        visible: marqueeTrack.scrollX < -1
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: 6
                                        z: 2
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: marqueeViewport.fadeEdgeColor }
                                            GradientStop { position: 1.0; color: "transparent" }
                                        }
                                    }

                                    Rectangle {
                                        visible: marqueeViewport.textW > marqueeViewport.maxW
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: 8
                                        z: 2
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: marqueeViewport.fadeEdgeColor }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: mediaPillMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.togglePopover("media")
                            }
                        }
                    }
                }

                // Smooth lateral-expanding capture countdown pill inside Central Island (0% idle CPU when inactive)
                Item {
                    id: countdownSlot
                    readonly property bool active: CaptureService.countdownRemaining > 0
                    readonly property real targetW: cdInnerRow.implicitWidth
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.barControlHeight
                    width: active ? targetW : 0
                    opacity: active ? 1.0 : 0.0
                    visible: width > 0.5 || active
                    clip: true

                    Behavior on width {
                        enabled: Theme.motionEnabled
                        NumberAnimation {
                            duration: Math.round(190 * Theme.motionScale)
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on opacity {
                        enabled: Theme.motionEnabled
                        NumberAnimation {
                            duration: Math.round(140 * Theme.motionScale)
                            easing.type: Easing.OutCubic
                        }
                    }

                    Row {
                        id: cdInnerRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1
                            height: 12
                            color: Theme.borderHairline
                        }

                        Rectangle {
                            id: countdownPill
                            anchors.verticalCenter: parent.verticalCenter
                            height: Theme.barControlHeight
                            implicitWidth: cdPillRow.implicitWidth + 14
                            radius: Theme.radiusRailControl
                            color: Theme.accentSubtle
                            border.width: Theme.borderWidth
                            border.color: Theme.accentBorder

                            Row {
                                id: cdPillRow
                                anchors.centerIn: parent
                                spacing: 5

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "crop"
                                    size: 12
                                    color: Theme.accent

                                    SequentialAnimation on opacity {
                                        running: countdownSlot.active && Theme.motionEnabled
                                        loops: Animation.Infinite
                                        NumberAnimation { from: 1.0; to: 0.45; duration: 480; easing.type: Easing.InOutSine }
                                        NumberAnimation { from: 0.45; to: 1.0; duration: 480; easing.type: Easing.InOutSine }
                                    }
                                }

                                UiText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    role: "body"
                                    tabular: true
                                    font.weight: Font.DemiBold
                                    text: CaptureService.countdownRemaining > 0 ? (CaptureService.countdownRemaining + " s") : "0 s"
                                    color: Theme.accent
                                }
                            }
                        }
                    }
                }

                // Conditional active screen recording pill (visible strictly while recording, 0% idle CPU)
                Rectangle {
                    visible: RecorderService.recording
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 12
                    color: Theme.borderHairline
                }

                Rectangle {
                    id: recordPill
                    visible: RecorderService.recording
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.barControlHeight
                    implicitWidth: recPillRow.implicitWidth + 14
                    radius: Theme.radiusRailControl
                    color: Theme.dangerSubtle
                    border.width: Theme.borderWidth
                    border.color: Theme.dangerBorder

                    StateOverlay {
                        hovered: recPillMouse.containsMouse
                        pressed: recPillMouse.pressed
                        tintColor: Theme.danger
                    }

                    Row {
                        id: recPillRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            id: recDot
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.danger

                            SequentialAnimation on opacity {
                                running: RecorderService.recording && Theme.motionLevel !== "off" && !LockService.locked
                                loops: Animation.Infinite
                                NumberAnimation { from: 1.0; to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                                NumberAnimation { from: 0.35; to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                            }
                        }

                        UiText {
                            anchors.verticalCenter: parent.verticalCenter
                            role: "body"
                            tabular: true
                            font.weight: Font.DemiBold
                            text: RecorderService.formatElapsed(RecorderService.elapsedSeconds)
                            color: Theme.danger
                        }
                    }

                    MouseArea {
                        id: recPillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: RecorderService.stop()
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 12
                    color: Theme.borderHairline
                }

                // Zone 2: Animated Notification Bell (hover pendulum + 12s unread reminder + ripple + badge)
                Rectangle {
                    id: bellButton
                    readonly property bool isNotifOpen: ControlCenterService.activePopover === "notifications"
                    readonly property int unread: NotificationService.unreadCount

                    width: unread > 0 ? 31 : 25
                    height: Theme.barControlHeight
                    radius: Theme.radiusRailControl
                    color: isNotifOpen ? Theme.accentSubtle : "transparent"
                    border.width: isNotifOpen ? Theme.borderWidth : 0
                    border.color: Theme.accentBorder

                    onXChanged: centerIsland.syncCenterAnchors()
                    onWidthChanged: centerIsland.syncCenterAnchors()

                    StateOverlay {
                        hovered: bellMouse.containsMouse
                        pressed: bellMouse.pressed
                        activeSurface: bellButton.isNotifOpen
                    }

                    transformOrigin: Item.Center
                    scale: bellMouse.pressed ? Theme.pressScaleButton : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                    }

                    // Concentric Coral ping ring (on toast archive & periodic unread reminder)
                    Rectangle {
                        id: bellRipple
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        radius: width / 2
                        color: "transparent"
                        border.width: 1.5
                        border.color: Theme.accent
                        opacity: 0.0
                        visible: opacity > 0.01

                        ParallelAnimation {
                            id: rippleAnim
                            NumberAnimation {
                                target: bellRipple; property: "width"
                                from: 12; to: 32; duration: Theme.motionEnabled ? Math.round(340 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: bellRipple; property: "height"
                                from: 12; to: 32; duration: Theme.motionEnabled ? Math.round(340 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: bellRipple; property: "opacity"
                                from: 0.78; to: 0.0; duration: Theme.motionEnabled ? Math.round(340 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Icon {
                        id: bellIcon
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: bellButton.unread > 0 ? -4 : 0
                        name: "bell"
                        size: 16
                        color: bellButton.isNotifOpen ? Theme.accent : Theme.textPrimary
                        transformOrigin: Item.Top

                        SequentialAnimation {
                            id: hoverSwingAnim
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 14; duration: 70; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: -11; duration: 75; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 6; duration: 75; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: -3; duration: 70; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 0; duration: 70; easing.type: Easing.InOutSine }
                        }

                        SequentialAnimation {
                            id: reminderSwingAnim
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 12; duration: 75; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: -10; duration: 80; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 7; duration: 75; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: -4; duration: 70; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 0; duration: 65; easing.type: Easing.InOutSine }
                        }

                        SequentialAnimation {
                            id: absorbSwingAnim
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 10; duration: 65; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: -7; duration: 75; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bellIcon; property: "rotation"; to: 0; duration: 70; easing.type: Easing.InOutSine }
                        }
                    }

                    Rectangle {
                        id: bellBadge
                        visible: bellButton.unread > 0
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 2
                        anchors.rightMargin: 2
                        height: 12
                        width: Math.max(12, badgeTxt.implicitWidth + 5)
                        radius: 6
                        color: Theme.accent
                        transformOrigin: Item.Center

                        SequentialAnimation {
                            id: badgePopAnim
                            NumberAnimation { target: bellBadge; property: "scale"; from: 1.0; to: 1.24; duration: 85; easing.type: Easing.OutCubic }
                            NumberAnimation { target: bellBadge; property: "scale"; from: 1.24; to: 1.0; duration: 95; easing.type: Easing.OutCubic }
                        }

                        UiText {
                            id: badgeTxt
                            anchors.centerIn: parent
                            role: "micro"
                            font.pointSize: 9 * 0.75
                            font.weight: Font.Bold
                            tabular: true
                            text: bellButton.unread > 9 ? "9+" : String(bellButton.unread)
                            color: Theme.textOnAccent
                        }
                    }

                    // 15s unread reminder strictly running: false when unread === 0 (0.00% idle CPU)
                    Timer {
                        interval: 15000
                        repeat: true
                        running: bellButton.unread > 0 && Theme.motionLevel !== "off" && !bellButton.isNotifOpen && !LockService.locked
                        onTriggered: {
                            if (!hoverSwingAnim.running && !absorbSwingAnim.running) {
                                rippleAnim.restart();
                                reminderSwingAnim.restart();
                            }
                        }
                    }

                    Connections {
                        target: NotificationService
                        function onBellAbsorbed() {
                            if (Theme.motionEnabled) {
                                rippleAnim.restart();
                                hoverSwingAnim.stop();
                                reminderSwingAnim.stop();
                                absorbSwingAnim.restart();
                                badgePopAnim.restart();
                            }
                        }
                    }

                    MouseArea {
                        id: bellMouse
                        anchors.fill: parent
                        z: 5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            if (Theme.motionEnabled && !hoverSwingAnim.running && !absorbSwingAnim.running) {
                                reminderSwingAnim.stop();
                                hoverSwingAnim.restart();
                            }
                        }
                        onClicked: ControlCenterService.togglePopover("notifications")
                    }
                }
            }
        }
    }

    // ========================================================================
    // ISLAND 3 — RIGHT: Systray, Status (Green Dots), Theme Toggle & kj Menu
    // ========================================================================
    Rectangle {
        id: rightIsland
        anchors.right: parent.right
        anchors.rightMargin: Theme.barSideMargin
        anchors.top: parent.top
        height: Theme.barHeight
        width: Math.ceil(rightRow.implicitWidth + (Theme.barRailPadding * 2))
        radius: Theme.radiusRail
        color: Theme.barRailBg
        antialiasing: true

        CrispBorder {
            radius: Theme.radiusRail
            borderWidth: Theme.borderWidth
            borderColor: Theme.borderFrosted
            z: 20
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
        }

        function syncRightBounds() {
            ControlCenterService.rightIslandX = x;
            ControlCenterService.rightIslandW = width;
        }
        Component.onCompleted: Qt.callLater(syncRightBounds)
        onXChanged: syncRightBounds()
        onWidthChanged: syncRightBounds()

        Row {
            id: rightRow
            anchors.centerIn: parent
            spacing: Theme.bentoSpacing

            // System Monitor Capsule (compact live metrics OR icon-only 0% idle CPU -> opens SystemMonitorPopover)
            Rectangle {
                id: monitorBlock
                readonly property bool isOpen: ControlCenterService.activePopover === "monitor"
                readonly property bool showInline: SettingsService.showBarMetrics
                readonly property int activeTemp: SystemMonitorService.cpuTemp >= 0
                    ? SystemMonitorService.cpuTemp
                    : SystemMonitorService.gpuTemp
                readonly property color tempColor: activeTemp >= 85
                    ? Theme.danger
                    : (activeTemp >= 75 ? Theme.warning : (isOpen ? Theme.accent : Theme.textPrimary))

                height: Theme.barModuleHeight
                implicitWidth: monitorBtn.implicitWidth + 6
                radius: Theme.radiusRailModule
                color: Theme.railModuleBg
                border.width: Theme.borderWidth
                border.color: Theme.railModuleBorder

                Behavior on color {
                    ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    id: monitorBtn
                    anchors.centerIn: parent
                    height: Theme.barControlHeight
                    implicitWidth: monitorBlock.showInline
                        ? (Math.ceil(monitorMetricsRow.implicitWidth) + 12)
                        : 24
                    radius: Theme.radiusRailControl
                    color: "transparent"
                    border.width: (monitorBlock.isOpen || monitorMouse.containsMouse) ? Theme.borderWidth : 0
                    border.color: monitorBlock.isOpen ? Theme.accentBorder : Theme.borderHairline

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.accentSubtle
                        opacity: monitorBlock.isOpen ? 1.0 : 0.0
                        Behavior on opacity {
                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }
                    }

                    StateOverlay {
                        hovered: monitorMouse.containsMouse
                        pressed: monitorMouse.pressed
                        activeSurface: monitorBlock.isOpen
                    }

                    // Avoid scaling wide NativeRendering metric text on press (prevents glyph/icon subpixel jitter)
                    transformOrigin: Item.Center
                    scale: (!monitorBlock.showInline && monitorMouse.pressed) ? Theme.pressScaleButton : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                    }

                    // Icon-only fallback when inline metrics are turned off (0% idle CPU)
                    Icon {
                        visible: !monitorBlock.showInline
                        anchors.centerIn: parent
                        name: "activity"
                        size: 14
                        color: monitorBlock.isOpen ? Theme.accent : Theme.textPrimary
                    }

                    // Compact live inline metrics (CPU + Temp + RAM + Net) anchored on exact integer pixels
                    Row {
                        id: monitorMetricsRow
                        visible: monitorBlock.showInline
                        x: Math.round((parent.width - implicitWidth) / 2)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        // CPU
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "cpu"
                                size: 13
                                color: Theme.accent
                            }

                            UiText {
                                id: cpuValText
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                tabular: true
                                font.weight: Font.Medium
                                text: SystemMonitorService.hasData ? (SystemMonitorService.cpuPct + "%") : "--"
                                color: monitorBlock.isOpen ? Theme.accent : Theme.textPrimary
                            }
                        }

                        // Temperature (CPU / GPU)
                        Row {
                            visible: monitorBlock.activeTemp >= 0
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "thermometer"
                                size: 13
                                color: monitorBlock.activeTemp >= 75 ? monitorBlock.tempColor : Theme.accent
                            }

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                tabular: true
                                font.weight: Font.Medium
                                text: monitorBlock.activeTemp + "°"
                                color: monitorBlock.tempColor
                            }
                        }

                        // RAM
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "memory-stick"
                                size: 13
                                color: Theme.accent
                            }

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                tabular: true
                                font.weight: Font.Medium
                                text: SystemMonitorService.hasData
                                    ? (SystemMonitorService.ramUsedGib.toFixed(1) + "G")
                                    : "--"
                                color: monitorBlock.isOpen ? Theme.accent : Theme.textPrimary
                            }
                        }

                        // Network download speed
                        Row {
                            visible: SystemMonitorService.hasData && SystemMonitorService.netIface.length > 0
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                font.weight: Font.DemiBold
                                text: "↓"
                                color: Theme.accent
                            }

                            UiText {
                                id: netValText
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                tabular: true
                                font.weight: Font.Medium
                                text: SystemMonitorService.formatSpeed(SystemMonitorService.netDownBps, true)
                                color: monitorBlock.isOpen ? Theme.accent : Theme.textPrimary
                            }
                        }

                        // Laptop battery indicator (hidden with 0px cost on desktops)
                        Row {
                            visible: SystemMonitorService.hasData && SystemMonitorService.batteryPresent
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: SystemMonitorService.batteryIconName
                                size: 13
                                color: SystemMonitorService.batteryCharging
                                    ? Theme.success
                                    : (SystemMonitorService.batteryCritical
                                        ? Theme.danger
                                        : (SystemMonitorService.batteryLow ? Theme.warning : Theme.accent))
                            }

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                tabular: true
                                font.weight: Font.Medium
                                text: SystemMonitorService.batteryPercent + "%"
                                color: SystemMonitorService.batteryCritical
                                    ? Theme.danger
                                    : (monitorBlock.isOpen ? Theme.accent : Theme.textPrimary)
                            }
                        }
                    }

                    MouseArea {
                        id: monitorMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.togglePopover("monitor")
                    }
                }
            }

            // Quick Utilities Capsule ([ folder  settings  theme ]) — grouped with airy padding
            Rectangle {
                id: quickAppsBlock
                height: Theme.barModuleHeight
                implicitWidth: quickAppsRow.implicitWidth + 8
                radius: Theme.radiusRailModule
                color: Theme.railModuleBg
                border.width: Theme.borderWidth
                border.color: Theme.railModuleBorder

                Behavior on color {
                    ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
                }

                Row {
                    id: quickAppsRow
                    anchors.centerIn: parent
                    spacing: 4

                    // Direct Files button (Super+E)
                    Rectangle {
                        id: filesQuickBtn
                        readonly property bool isActive: FilesService.open

                        anchors.verticalCenter: parent.verticalCenter
                        height: Theme.barControlHeight
                        width: 24
                        radius: Theme.radiusRailControl
                        color: isActive ? Theme.accentSubtle : "transparent"
                        border.width: (isActive || filesQuickMouse.containsMouse) ? Theme.borderWidth : 0
                        border.color: isActive ? Theme.accentBorder : Theme.borderHairline

                        Behavior on border.color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        StateOverlay {
                            hovered: filesQuickMouse.containsMouse
                            pressed: filesQuickMouse.pressed
                            activeSurface: filesQuickBtn.isActive
                        }

                        transformOrigin: Item.Center
                        scale: filesQuickMouse.pressed ? Theme.pressScaleButton : 1.0
                        Behavior on scale {
                            NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                        }

                        Icon {
                            anchors.centerIn: parent
                            name: "folder"
                            size: 15
                            color: filesQuickBtn.isActive ? Theme.accent : Theme.textPrimary
                        }

                        MouseArea {
                            id: filesQuickMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ControlCenterService.hide();
                                FilesService.toggleWindow("");
                            }
                        }
                    }

                    // Direct Settings button
                    Rectangle {
                        id: settingsQuickBtn
                        readonly property bool isActive: ControlCenterService.settingsOpen

                        anchors.verticalCenter: parent.verticalCenter
                        height: Theme.barControlHeight
                        width: 24
                        radius: Theme.radiusRailControl
                        color: isActive ? Theme.accentSubtle : "transparent"
                        border.width: (isActive || settingsQuickMouse.containsMouse) ? Theme.borderWidth : 0
                        border.color: isActive ? Theme.accentBorder : Theme.borderHairline

                        Behavior on border.color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        StateOverlay {
                            hovered: settingsQuickMouse.containsMouse
                            pressed: settingsQuickMouse.pressed
                            activeSurface: settingsQuickBtn.isActive
                        }

                        transformOrigin: Item.Center
                        scale: settingsQuickMouse.pressed ? Theme.pressScaleButton : 1.0
                        Behavior on scale {
                            NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                        }

                        Icon {
                            anchors.centerIn: parent
                            name: "settings"
                            size: 15
                            color: settingsQuickBtn.isActive ? Theme.accent : Theme.textPrimary
                        }

                        MouseArea {
                            id: settingsQuickMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.toggleSettings("")
                        }
                    }

                    // Safe Shell + Umbriel reload button
                    Rectangle {
                        id: reloadQuickBtn
                        property bool reloading: false

                        anchors.verticalCenter: parent.verticalCenter
                        height: Theme.barControlHeight
                        width: 24
                        radius: Theme.radiusRailControl
                        color: "transparent"
                        border.width: (reloading || reloadQuickMouse.containsMouse) ? Theme.borderWidth : 0
                        border.color: Theme.accentBorder

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Theme.accentSubtle
                            opacity: (reloadQuickBtn.reloading || reloadQuickMouse.containsMouse) ? 1.0 : 0.0
                            Behavior on opacity {
                                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }
                        }

                        StateOverlay {
                            hovered: reloadQuickMouse.containsMouse
                            pressed: reloadQuickMouse.pressed
                            activeSurface: reloadQuickBtn.reloading
                        }

                        transformOrigin: Item.Center
                        scale: reloadQuickMouse.pressed ? Theme.pressScaleButton : 1.0
                        Behavior on scale {
                            NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                        }

                        Icon {
                            id: reloadQuickIcon
                            anchors.centerIn: parent
                            name: "refresh-cw"
                            size: 14
                            color: (reloadQuickBtn.reloading || reloadQuickMouse.containsMouse) ? Theme.accent : Theme.textPrimary

                            RotationAnimation on rotation {
                                from: 0
                                to: 360
                                duration: 700
                                loops: Animation.Infinite
                                running: reloadQuickBtn.reloading && Theme.motionEnabled
                            }
                        }

                        MouseArea {
                            id: reloadQuickMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !reloadQuickBtn.reloading
                            cursorShape: reloadQuickBtn.reloading ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: {
                                reloadQuickBtn.reloading = true;
                                ControlCenterService.hide();
                                LauncherService.hide();
                                CaptureService.close();
                                Quickshell.execDetached([
                                    SettingsService.helperPath,
                                    "reload-shell",
                                    SettingsService.umbrielConfigPath
                                ]);
                            }
                        }
                    }

                    // Inline Theme Switcher (Light / Dark) grouped in the same capsule
                    ThemeTogglerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        compactInline: true
                    }
                }
            }

            // SystemTray + Status Module ([ Tray │ 🔊 25% 🖧● ᛒ● ])
            Rectangle {
                id: systemBlock
                height: Theme.barModuleHeight
                implicitWidth: systemBlockRow.implicitWidth + (Theme.barModuleInnerPad * 2)
                radius: Theme.radiusRailModule
                color: Theme.railModuleBg
                border.width: Theme.borderWidth
                border.color: Theme.railModuleBorder

                Behavior on color {
                    ColorAnimation { duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
                }

                Row {
                    id: systemBlockRow
                    anchors.centerIn: parent
                    spacing: 6

                    // Conditional SystemTray (0px + hidden divider when empty)
                    Row {
                        id: trayRow
                        visible: barWindow.trayItems.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Repeater {
                            model: barWindow.visibleTrayItems

                            delegate: Rectangle {
                                id: trayButton
                                required property var modelData

                                width: Theme.barControlHeight
                                height: Theme.barControlHeight
                                radius: Theme.radiusRailControl
                                color: "transparent"

                                StateOverlay {
                                    hovered: trayMouseArea.containsMouse
                                    pressed: trayMouseArea.pressed
                                }

                                transformOrigin: Item.Center
                                scale: trayMouseArea.pressed ? Theme.pressScaleButton : 1.0
                                Behavior on scale {
                                    NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                                }

                                Image {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14
                                    source: trayButton.modelData ? trayButton.modelData.icon : ""
                                    sourceSize: Qt.size(Math.round(14 * barWindow.dpr), Math.round(14 * barWindow.dpr))
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    mipmap: false
                                }

                                MouseArea {
                                    id: trayMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        const item = trayButton.modelData;
                                        if (!item) {
                                            ControlCenterService.hide();
                                            return;
                                        }
                                        if ((mouse.button === Qt.RightButton || item.onlyMenu) && item.hasMenu) {
                                            const pos = trayButton.mapToItem(null, trayButton.width / 2, trayButton.height);
                                            ControlCenterService.openTrayMenu(item, pos.x, barWindow.screen);
                                        } else {
                                            ControlCenterService.hide();
                                            if (mouse.button === Qt.MiddleButton) {
                                                item.secondaryActivate();
                                            } else {
                                                item.activate();
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: barWindow.overflowTrayItems.length > 0
                            width: Theme.barControlHeight
                            height: Theme.barControlHeight
                            radius: Theme.radiusRailControl
                            color: ControlCenterService.trayOverflowOpen ? Theme.surfaceActive : "transparent"

                            StateOverlay {
                                hovered: overflowMouse.containsMouse
                                pressed: overflowMouse.pressed
                                activeSurface: ControlCenterService.trayOverflowOpen
                            }

                            transformOrigin: Item.Center
                            scale: overflowMouse.pressed ? Theme.pressScaleButton : 1.0
                            Behavior on scale {
                                NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                            }

                            Icon {
                                anchors.centerIn: parent
                                name: "chevron-right"
                                size: 14
                                rotation: ControlCenterService.trayOverflowOpen ? 270 : 90
                                color: ControlCenterService.trayOverflowOpen ? Theme.textOnActive : Theme.textSecondary

                                Behavior on rotation {
                                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                }
                            }

                            MouseArea {
                                id: overflowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.toggleTrayOverflow(barWindow.screen)
                            }
                        }
                    }

                    Rectangle {
                        visible: barWindow.trayItems.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: 12
                        color: Theme.borderHairline
                    }

                    // Status zone: Volume % + Network (side green dot) + Bluetooth (side green dot) -> ControlCenterPopover
                    Rectangle {
                        id: statusPill
                        readonly property bool isHubOpen: ControlCenterService.activePopover === "control"
                        readonly property color statusDotColor: Theme.success

                        height: Theme.barControlHeight
                        implicitWidth: statusRow.implicitWidth + 14
                        radius: Theme.radiusRailControl
                        color: isHubOpen ? Theme.barActiveBg : "transparent"
                        border.width: isHubOpen ? Theme.borderWidth : 0
                        border.color: Theme.barActiveBorder

                        StateOverlay {
                            hovered: statusMouse.containsMouse
                            pressed: statusMouse.pressed
                            activeSurface: statusPill.isHubOpen
                        }

                        Row {
                            id: statusRow
                            x: Math.round((parent.width - width) / 2)
                            y: Math.round((parent.height - height) / 2)
                            spacing: 10

                            // Microphone in use: mic glyph + 6px danger dot, only while an app records
                            // from a microphone (PipeWire stream bindings; zero cost when idle)
                            Row {
                                visible: AudioService.micInUse
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: AudioService.micMuted ? "mic-off" : "mic"
                                    size: 16
                                    color: statusPill.isHubOpen
                                        ? Theme.textOnActive
                                        : (AudioService.micMuted ? Theme.textMuted : Theme.textPrimary)
                                }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: AudioService.micMuted ? Theme.textMuted : Theme.danger
                                }
                            }

                            // Volume
                            Row {
                                visible: AudioService.available
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: AudioService.muted
                                        ? "volume-x"
                                        : (AudioService.volumePercent < 40 ? "volume-1" : "volume-2")
                                    size: 16
                                    color: statusPill.isHubOpen
                                        ? Theme.textOnActive
                                        : (AudioService.muted ? Theme.textMuted : Theme.textPrimary)
                                }

                                UiText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.ceil(implicitWidth)
                                    role: "title"
                                    font.weight: Font.Medium
                                    tabular: true
                                    text: (AudioService.muted ? 0 : AudioService.volumePercent) + "%"
                                    color: statusPill.isHubOpen
                                        ? Theme.textOnActive
                                        : (AudioService.muted ? Theme.textMuted : Theme.textPrimary)
                                }
                            }

                            // Network icon (crisp 16px, integer-aligned) + lateral 2x10 ceramic status micro-bar
                            Row {
                                visible: NetworkService.available
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: barWindow.networkIconName
                                    size: 16
                                    color: statusPill.isHubOpen
                                        ? Theme.textOnActive
                                        : (barWindow.networkConnected ? Theme.textPrimary : Theme.textMuted)
                                }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2
                                    height: 10
                                    radius: 1
                                    color: barWindow.networkConnected ? statusPill.statusDotColor : Theme.textMuted
                                    opacity: barWindow.networkConnected ? 1.0 : 0.25
                                }
                            }

                            // Bluetooth icon (crisp 16px, integer-aligned) + lateral 2x10 ceramic status micro-bar
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: BluetoothService.powered ? "bluetooth" : "bluetooth-off"
                                    size: 16
                                    opacity: BluetoothService.powered ? 1.0 : 0.45
                                    color: statusPill.isHubOpen
                                        ? Theme.textOnActive
                                        : (BluetoothService.powered ? Theme.textPrimary : Theme.textMuted)
                                }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2
                                    height: 10
                                    radius: 1
                                    color: (BluetoothService.powered && BluetoothService.hasConnectedDevice)
                                        ? statusPill.statusDotColor
                                        : Theme.textMuted
                                    opacity: (BluetoothService.powered && BluetoothService.hasConnectedDevice) ? 1.0 : 0.25
                                }
                            }
                        }

                        MouseArea {
                            id: statusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.MiddleButton) {
                                    AudioService.toggleMute(true);
                                } else {
                                    ControlCenterService.toggle("");
                                }
                            }
                            onWheel: function(wheel) {
                                if (wheel.angleDelta.y > 0) {
                                    AudioService.stepVolume(0.05);
                                } else if (wheel.angleDelta.y < 0) {
                                    AudioService.stepVolume(-0.05);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Lazy overflow popover for SystemTray items beyond the visible limit (aligned under Island 3)
    Loader {
        active: ControlCenterService.trayOverflowOpen
            && (!ControlCenterService.trayOverflowScreen || ControlCenterService.trayOverflowScreen === barWindow.screen)
            && barWindow.overflowTrayItems.length > 0
        sourceComponent: Component {
            PanelWindow {
                screen: barWindow.screen
                anchors {
                    top: true
                    right: true
                }
                margins {
                    top: Theme.popoverTopOffset
                    right: Theme.barSideMargin
                }
                implicitWidth: overflowRow.implicitWidth + (Theme.bentoPadding * 2) + 12
                implicitHeight: 36 + (Theme.bentoPadding * 2)
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"

                WlrLayershell.namespace: "kj-popover"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: ControlCenterService.trayOverflowOpen
                    ? WlrKeyboardFocus.Exclusive
                    : WlrKeyboardFocus.None

                Item {
                    focus: true
                    Keys.onEscapePressed: ControlCenterService.trayOverflowOpen = false
                }

                SurfaceCard {
                    bento: true
                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Theme.bentoPadding
                        radius: Theme.bentoCardRadius
                        color: Theme.railModuleBg

                        Row {
                            id: overflowRow
                            anchors.centerIn: parent
                            spacing: 4

                            Repeater {
                                model: barWindow.overflowTrayItems

                                delegate: Rectangle {
                                    id: ovBtn
                                    required property var modelData
                                    width: 26
                                    height: 26
                                    radius: Theme.bentoRowRadius
                                    color: "transparent"

                                    StateOverlay {
                                        hovered: ovMouse.containsMouse
                                        pressed: ovMouse.pressed
                                    }

                                    Image {
                                        anchors.centerIn: parent
                                        width: 14
                                        height: 14
                                        source: ovBtn.modelData ? ovBtn.modelData.icon : ""
                                        sourceSize: Qt.size(Math.round(14 * barWindow.dpr), Math.round(14 * barWindow.dpr))
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: false
                                    }

                                    MouseArea {
                                        id: ovMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function(mouse) {
                                            ControlCenterService.trayOverflowOpen = false;
                                            const item = ovBtn.modelData;
                                            if (!item) {
                                                return;
                                            }
                                            if ((mouse.button === Qt.RightButton || item.onlyMenu) && item.hasMenu) {
                                                const anchorX = barWindow.width - Theme.barSideMargin - 118;
                                                ControlCenterService.openTrayMenu(item, anchorX, barWindow.screen);
                                            } else if (mouse.button === Qt.MiddleButton) {
                                                item.secondaryActivate();
                                            } else {
                                                item.activate();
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
}
