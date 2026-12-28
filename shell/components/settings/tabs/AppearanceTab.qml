import QtQuick
import QtQuick.Layouts
import "../../../theme"
import "../../../i18n"
import "../../../services"
import "../../ui"
import ".."

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: Theme.bentoSpacing

    Component.onCompleted: {
        SettingsService.refreshInstalledThemes();
        SettingsService.refreshWallpapers();
    }

    // ========================================================================
    // Card 1: Theme visual cards + Kinetics segmented control
    // ========================================================================
    BentoCard {
        pad: 10
        spacing: Theme.space2

        UiText {
            role: "micro"
            font.weight: Font.DemiBold
            text: Strings.settingsSectionThemeMotion.toUpperCase()
            color: Theme.textMuted
        }

        GridLayout {
            objectName: "app-theme"
            width: parent.width
            columns: 2
            columnSpacing: Theme.space2

            // Light theme card
            Rectangle {
                id: lightThemeCard
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                radius: Theme.radiusControl
                color: Theme.surfaceSecondary
                border.width: !Theme.isDark ? 2 : Theme.borderWidth
                border.color: !Theme.isDark
                    ? Theme.accent
                    : (lightCardMouse.containsMouse ? Theme.borderHover : Theme.railModuleBorder)

                Behavior on border.color {
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                StateOverlay {
                    hovered: lightCardMouse.containsMouse
                    pressed: lightCardMouse.pressed
                }

                transformOrigin: Item.Center
                scale: lightCardMouse.pressed ? Theme.pressScaleCard : 1.0
                Behavior on scale {
                    NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6

                    Rectangle {
                        width: parent.width
                        height: 44
                        radius: Theme.bentoRowRadius
                        color: Theme.gray100
                        border.width: 1
                        border.color: Theme.gray300

                        Rectangle {
                            anchors.top: parent.top
                            anchors.topMargin: 5
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width * 0.56
                            height: 10
                            radius: 4
                            color: Theme.gray50
                            border.width: 1
                            border.color: Theme.gray400
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 5
                            height: 18
                            spacing: 4

                            Rectangle {
                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 2
                                color: Theme.gray50
                                border.width: 1
                                border.color: Theme.gray300
                            }
                            Rectangle {
                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 2
                                color: Theme.gray50
                                border.width: 1
                                border.color: Theme.gray300
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: 16

                        UiText {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            role: "body"
                            font.weight: !Theme.isDark ? Font.DemiBold : Font.Medium
                            text: Strings.themeLight
                            color: Theme.textPrimary
                        }

                        UiText {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            role: "micro"
                            text: "#F7F7F7"
                            color: Theme.textMuted
                        }
                    }
                }

                MouseArea {
                    id: lightCardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsService.setThemeMode("light")
                }
            }

            // Dark theme card
            Rectangle {
                id: darkThemeCard
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                radius: Theme.radiusControl
                color: Theme.surfaceSecondary
                border.width: Theme.isDark ? 2 : Theme.borderWidth
                border.color: Theme.isDark
                    ? Theme.accent
                    : (darkCardMouse.containsMouse ? Theme.borderHover : Theme.railModuleBorder)

                Behavior on border.color {
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                StateOverlay {
                    hovered: darkCardMouse.containsMouse
                    pressed: darkCardMouse.pressed
                }

                transformOrigin: Item.Center
                scale: darkCardMouse.pressed ? Theme.pressScaleCard : 1.0
                Behavior on scale {
                    NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6

                    Rectangle {
                        width: parent.width
                        height: 44
                        radius: Theme.bentoRowRadius
                        color: Theme.gray800
                        border.width: 1
                        border.color: Theme.gray600

                        Rectangle {
                            anchors.top: parent.top
                            anchors.topMargin: 5
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width * 0.56
                            height: 10
                            radius: 4
                            color: Theme.gray700
                            border.width: 1
                            border.color: Theme.gray500
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 5
                            height: 18
                            spacing: 4

                            Rectangle {
                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 2
                                color: Theme.gray700
                                border.width: 1
                                border.color: Theme.gray600
                            }
                            Rectangle {
                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 2
                                color: Theme.gray700
                                border.width: 1
                                border.color: Theme.gray600
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: 16

                        UiText {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            role: "body"
                            font.weight: Theme.isDark ? Font.DemiBold : Font.Medium
                            text: Strings.themeDark
                            color: Theme.textPrimary
                        }

                        UiText {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            role: "micro"
                            text: "#141414"
                            color: Theme.textMuted
                        }
                    }
                }

                MouseArea {
                    id: darkCardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsService.setThemeMode("dark")
                }
            }
        }

        // Automatic Light / Dark theme by time of day
        SettingsRow {
            objectName: "app-auto-theme"
            showDivider: true
            title: Strings.settingsAutoThemeLabel
            description: Strings.settingsAutoThemeDesc

            KjSwitch {
                checked: SettingsService.autoThemeEnabled
                onToggled: function(val) { SettingsService.setAutoThemeEnabled(val); }
            }
        }

        // Schedule hours (Light start / Dark start) — visible only when auto-theme is enabled
        RowLayout {
            visible: SettingsService.autoThemeEnabled
            width: parent.width
            spacing: Theme.space2

            // Light from stepper
            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: Theme.radiusControl
                color: Theme.surfaceSecondary

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "sun"
                        size: 13
                        color: Theme.accent
                    }

                    UiText {
                        anchors.verticalCenter: parent.verticalCenter
                        role: "caption"
                        text: Strings.settingsAutoThemeLightAt
                        color: Theme.textSecondary
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Rectangle {
                        width: 24; height: 24; radius: 6; color: Theme.surfaceCard
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
                        StateOverlay { hovered: lightDecM.containsMouse; pressed: lightDecM.pressed }
                        UiText { anchors.centerIn: parent; role: "body"; text: "−"; color: Theme.textPrimary }
                        MouseArea {
                            id: lightDecM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: SettingsService.setAutoThemeLightHour(SettingsService.autoThemeLightHour - 1)
                        }
                    }

                    UiText {
                        width: 40
                        horizontalAlignment: Text.AlignHCenter
                        anchors.verticalCenter: parent.verticalCenter
                        role: "caption"
                        tabular: true
                        font.weight: Font.DemiBold
                        text: Strings.padTwo(SettingsService.autoThemeLightHour) + ":00"
                        color: Theme.textPrimary
                    }

                    Rectangle {
                        width: 24; height: 24; radius: 6; color: Theme.surfaceCard
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
                        StateOverlay { hovered: lightIncM.containsMouse; pressed: lightIncM.pressed }
                        UiText { anchors.centerIn: parent; role: "body"; text: "+"; color: Theme.textPrimary }
                        MouseArea {
                            id: lightIncM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: SettingsService.setAutoThemeLightHour(SettingsService.autoThemeLightHour + 1)
                        }
                    }
                }
            }

            // Dark from stepper
            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: Theme.radiusControl
                color: Theme.surfaceSecondary

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "moon"
                        size: 13
                        color: Theme.accent
                    }

                    UiText {
                        anchors.verticalCenter: parent.verticalCenter
                        role: "caption"
                        text: Strings.settingsAutoThemeDarkAt
                        color: Theme.textSecondary
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Rectangle {
                        width: 24; height: 24; radius: 6; color: Theme.surfaceCard
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
                        StateOverlay { hovered: darkDecM.containsMouse; pressed: darkDecM.pressed }
                        UiText { anchors.centerIn: parent; role: "body"; text: "−"; color: Theme.textPrimary }
                        MouseArea {
                            id: darkDecM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: SettingsService.setAutoThemeDarkHour(SettingsService.autoThemeDarkHour - 1)
                        }
                    }

                    UiText {
                        width: 40
                        horizontalAlignment: Text.AlignHCenter
                        anchors.verticalCenter: parent.verticalCenter
                        role: "caption"
                        tabular: true
                        font.weight: Font.DemiBold
                        text: Strings.padTwo(SettingsService.autoThemeDarkHour) + ":00"
                        color: Theme.textPrimary
                    }

                    Rectangle {
                        width: 24; height: 24; radius: 6; color: Theme.surfaceCard
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
                        StateOverlay { hovered: darkIncM.containsMouse; pressed: darkIncM.pressed }
                        UiText { anchors.centerIn: parent; role: "body"; text: "+"; color: Theme.textPrimary }
                        MouseArea {
                            id: darkIncM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: SettingsService.setAutoThemeDarkHour(SettingsService.autoThemeDarkHour + 1)
                        }
                    }
                }
            }
        }

        // Plasma-style animation speed slider (Slow -> Relaxed -> Normal -> Fast -> Instant)
        SettingsRow {
            objectName: "app-motion"
            showDivider: true
            title: Strings.settingsMotionLabel
            description: Strings.settingsMotionDesc

            Row {
                spacing: 10
                anchors.verticalCenter: parent.verticalCenter

                readonly property var speedStops: [1.6, 1.25, 1.0, 0.6, 0.0]
                readonly property var speedLabels: [
                    Strings.settingsAnimSlow,
                    Strings.settingsAnimRelaxed,
                    Strings.settingsAnimNormal,
                    Strings.settingsAnimFast,
                    Strings.settingsAnimInstant
                ]
                readonly property int activeStopIndex: {
                    const cur = SettingsService.animationSpeed;
                    let bestIdx = 2;
                    let bestDiff = 999;
                    for (let i = 0; i < speedStops.length; ++i) {
                        const d = Math.abs(speedStops[i] - cur);
                        if (d < bestDiff) {
                            bestDiff = d;
                            bestIdx = i;
                        }
                    }
                    return bestIdx;
                }

                Item {
                    id: animSlider
                    anchors.verticalCenter: parent.verticalCenter
                    width: 156
                    height: 24

                    readonly property real ratio: parent.activeStopIndex / 4.0

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 4
                        radius: 2
                        color: Theme.surfaceTrack

                        Rectangle {
                            width: Math.round(parent.width * animSlider.ratio)
                            height: parent.height
                            radius: 2
                            color: Theme.accent
                        }
                    }

                    // 5 subtle Plasma-style tick notches
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            required property int index
                            width: 2
                            height: 6
                            radius: 1
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.round((parent.width - 12) * (index / 4.0)) + 5
                            color: index <= animSlider.parent.activeStopIndex ? Theme.accent : Theme.borderHover
                            opacity: 0.55
                        }
                    }

                    // Coral thumb
                    Rectangle {
                        width: 12
                        height: 12
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.round((parent.width - width) * animSlider.ratio)
                        color: Theme.accent
                        scale: animSliderMouse.pressed ? 1.18 : (animSliderMouse.containsMouse ? 1.1 : 1.0)
                        Behavior on scale {
                            enabled: Theme.motionEnabled
                            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                        }
                    }

                    MouseArea {
                        id: animSliderMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        function applyX(mx) {
                            const frac = Math.max(0, Math.min(1, (mx - 6) / Math.max(1, width - 12)));
                            const idx = Math.round(frac * 4);
                            SettingsService.setAnimationSpeed(animSlider.parent.speedStops[idx]);
                        }
                        onPressed: function(mouse) { applyX(mouse.x); }
                        onPositionChanged: function(mouse) { if (pressed) applyX(mouse.x); }
                    }
                }

                UiText {
                    width: 72
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    role: "caption"
                    font.weight: Font.Medium
                    text: parent.speedLabels[parent.activeStopIndex]
                    color: Theme.textPrimary
                }
            }
        }
    }

    // ========================================================================
    // Card 1b: Wallpaper (bundled default + images from the XDG Pictures folder)
    // ========================================================================
    BentoCard {
        objectName: "app-wallpaper"
        pad: 10
        spacing: Theme.space2

        Item {
            width: parent.width
            height: 24

            UiText {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                role: "micro"
                font.weight: Font.DemiBold
                text: Strings.settingsSectionWallpaper.toUpperCase()
                color: Theme.textMuted
            }

            ActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                size: "small"
                text: Strings.settingsWallpaperOpenFolder
                onClicked: FilesService.openWindow(SettingsService.picturesDir)
            }
        }

        UiText {
            width: parent.width
            role: "caption"
            wrapMode: Text.WordWrap
            text: SettingsService.wallpaperCandidates.length > 0
                ? Strings.settingsWallpaperHint
                : Strings.settingsWallpaperEmpty
            color: Theme.textSecondary
        }

        GridLayout {
            width: parent.width
            columns: 4
            columnSpacing: Theme.space2
            rowSpacing: Theme.space2

            Repeater {
                // First tile is the bundled default (path ""), then the user's pictures
                model: [{ name: Strings.settingsWallpaperDefault, path: "" }].concat(SettingsService.wallpaperCandidates)

                delegate: Rectangle {
                    id: wpTile
                    required property var modelData
                    readonly property bool active: SettingsService.wallpaperPath === modelData.path

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(width * 9 / 16)
                    radius: Theme.radiusControl
                    color: Theme.surfaceSecondary
                    clip: true
                    border.width: active ? 2 : Theme.borderWidth
                    border.color: active
                        ? Theme.accent
                        : (wpMouse.containsMouse ? Theme.borderHover : Theme.railModuleBorder)

                    Image {
                        anchors.fill: parent
                        anchors.margins: wpTile.border.width
                        source: wpTile.modelData.path === "" ? Theme.defaultWallpaper : Theme.fileUrl(wpTile.modelData.path)
                        // Small decode size: thumbnails only, never full-resolution textures
                        sourceSize: Qt.size(240, 135)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                    }

                    // Label only on the default tile (user pictures speak for themselves)
                    Rectangle {
                        visible: wpTile.modelData.path === ""
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: 5
                        width: defLabel.implicitWidth + 10
                        height: defLabel.implicitHeight + 4
                        radius: Theme.bentoRowRadius
                        color: Theme.railModuleBg

                        UiText {
                            id: defLabel
                            anchors.centerIn: parent
                            role: "micro"
                            text: wpTile.modelData.name
                            color: Theme.textPrimary
                        }
                    }

                    StateOverlay {
                        hovered: wpMouse.containsMouse
                        pressed: wpMouse.pressed
                    }

                    MouseArea {
                        id: wpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: SettingsService.setWallpaper(wpTile.modelData.path)
                    }
                }
            }
        }
    }

    // ========================================================================
    // Card 2: GTK3/GTK4 themes + Cursor + Monochrome Preview
    // ========================================================================
    BentoCard {
        pad: 10
        spacing: Theme.space2

        UiText {
            role: "micro"
            font.weight: Font.DemiBold
            text: Strings.settingsSectionGtk.toUpperCase()
            color: Theme.textMuted
        }

        // GTK Theme selector
        Column {
            objectName: "app-gtk"
            width: parent.width
            spacing: 6

            UiText {
                role: "body"
                text: Strings.settingsGtkThemeLabel
                color: Theme.textPrimary
            }

            UiText {
                role: "micro"
                text: Strings.settingsGtkThemeDesc + " (prefer-" + Theme.mode + ")"
                color: Theme.textMuted
            }

            Flow {
                width: parent.width
                spacing: 4

                Repeater {
                    model: SettingsService.installedGtkThemes

                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool active: SettingsService.gtkTheme === modelData
                        height: 24
                        implicitWidth: gtkChipTxt.implicitWidth + 14
                        radius: Theme.bentoRowRadius
                        color: active ? Theme.surfaceActive : Theme.surfaceSecondary

                        StateOverlay {
                            hovered: gtkChipMouse.containsMouse
                            pressed: gtkChipMouse.pressed
                            activeSurface: active
                        }
                        border.width: Theme.borderWidth
                        border.color: active ? Theme.borderActive : Theme.railModuleBorder

                        UiText {
                            id: gtkChipTxt
                            anchors.centerIn: parent
                            role: "caption"
                            font.weight: active ? Font.DemiBold : Font.Medium
                            text: modelData
                            color: active ? Theme.textOnActive : Theme.textPrimary
                        }

                        MouseArea {
                            id: gtkChipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SettingsService.setGtkTheme(modelData)
                        }
                    }
                }
            }
        }

        // Cursor theme selector
        Column {
            objectName: "app-cursor"
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: Theme.borderWidth
                color: Theme.railModuleBorder
            }

            UiText {
                role: "body"
                text: Strings.settingsCursorPackLabel
                color: Theme.textPrimary
            }

            Flow {
                width: parent.width
                spacing: 4

                Repeater {
                    model: SettingsService.installedCursorThemes

                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool active: SettingsService.cursorPack === modelData
                        height: 24
                        implicitWidth: curChipTxt.implicitWidth + 14
                        radius: Theme.bentoRowRadius
                        color: active ? Theme.surfaceActive : Theme.surfaceSecondary

                        StateOverlay {
                            hovered: curChipMouse.containsMouse
                            pressed: curChipMouse.pressed
                            activeSurface: active
                        }
                        border.width: Theme.borderWidth
                        border.color: active ? Theme.borderActive : Theme.railModuleBorder

                        UiText {
                            id: curChipTxt
                            anchors.centerIn: parent
                            role: "caption"
                            font.weight: active ? Font.DemiBold : Font.Medium
                            text: modelData
                            color: active ? Theme.textOnActive : Theme.textPrimary
                        }

                        MouseArea {
                            id: curChipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SettingsService.setCursor(modelData, SettingsService.cursorSize)
                        }
                    }
                }
            }
        }

        // Cursor size (24px | 32px)
        SettingsRow {
            showDivider: true
            title: Strings.settingsCursorSizeLabel

            SegmentedControl {
                model: [
                    { value: 24, label: "24 px" },
                    { value: 32, label: "32 px" }
                ]
                currentValue: SettingsService.cursorSize
                textRole: "caption"
                tabular: true
                horizontalPad: 7
                onSelected: function(val) { SettingsService.setCursor(SettingsService.cursorPack, val); }
            }
        }

        // Qt5 / Qt6 synchronization (qt6ct + Ceramic Coral palette)
        SettingsRow {
            objectName: "app-qt"
            showDivider: true
            title: Strings.settingsQtSyncLabel
            description: SettingsService.qt6ctInstalled
                ? (Theme.isDark ? "kj-ceramic-coral-dark.conf" : "kj-ceramic-coral-light.conf")
                : Strings.settingsQtInactive

            CeramicSwitch {
                checked: SettingsService.qtSyncEnabled
                interactive: SettingsService.qt6ctInstalled
                opacity: SettingsService.qt6ctInstalled ? 1.0 : 0.45
                onToggled: function(nextVal) {
                    SettingsService.setQtSyncEnabled(nextVal);
                }
            }
        }

        // Qt widget style (Fusion | Breeze if installed)
        SettingsRow {
            visible: SettingsService.qt6ctInstalled
            showDivider: true
            title: Strings.settingsQtStyleLabel

            SegmentedControl {
                model: SettingsService.availableQtStyles
                currentValue: SettingsService.qtStyle
                textRole: "caption"
                horizontalPad: 7
                onSelected: function(val) { SettingsService.setQtStyle(val); }
            }
        }

        // Defensive warning banner when qt6ct is not installed or QT_QPA_PLATFORMTHEME is unset
        Rectangle {
            visible: !SettingsService.qt6ctInstalled || !SettingsService.qtPlatformThemeConfigured
            width: parent.width
            implicitHeight: qtWarnRow.implicitHeight + 12
            radius: Theme.radiusControl
            color: Theme.warningSubtle
            border.width: Theme.borderWidth
            border.color: Theme.warningBorder

            Row {
                id: qtWarnRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 8
                spacing: 8

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "alert-triangle"
                    size: 14
                    color: Theme.warning
                }

                UiText {
                    width: parent.width - 22
                    role: "micro"
                    text: !SettingsService.qt6ctInstalled
                        ? Strings.settingsQtMissingBanner
                        : Strings.settingsQtEnvHint
                    color: Theme.warning
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Monochrome GTK & Qt preview box
        Rectangle {
            width: parent.width
            height: 44
            radius: Theme.radiusControl
            color: Theme.surfaceSecondary
            border.width: Theme.borderWidth
            border.color: Theme.railModuleBorder

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: prevBtns.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                UiText {
                    width: parent.width
                    role: "caption"
                    font.weight: Font.DemiBold
                    text: Strings.settingsPreviewTitle + " · " + SettingsService.gtkTheme
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                }

                UiText {
                    width: parent.width
                    role: "micro"
                    tabular: true
                    text: {
                        const qtInfo = (SettingsService.qt6ctInstalled && SettingsService.qtSyncEnabled)
                            ? ("Qt " + SettingsService.qtStyle + " (" + (Theme.isDark ? Strings.themeDark : Strings.themeLight) + ")")
                            : Strings.settingsQtInactive;
                        return SettingsService.cursorPack + " " + SettingsService.cursorSize + " px · " + qtInfo;
                    }
                    color: Theme.textMuted
                    elide: Text.ElideRight
                }
            }

            Row {
                id: prevBtns
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                ActionButton {
                    size: "small"
                    text: Strings.settingsPreviewSecondary
                }

                ActionButton {
                    size: "small"
                    variant: "primary"
                    text: Strings.settingsPreviewPrimary
                }
            }
        }
    }
}
