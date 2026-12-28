import QtQuick
import Quickshell
import "../../../theme"
import "../../../i18n"
import "../../../services"
import "../../ui"
import ".."

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: Theme.bentoSpacing

    // Local slider mirror for smooth 180Hz dragging
    property real draftFxVol: SettingsService.soundVolume
    property bool draggingFxVol: false

    Component.onCompleted: AudioService.acquireMixerWatch()
    Component.onDestruction: AudioService.releaseMixerWatch()

    Connections {
        target: SettingsService
        function onSoundVolumeChanged() {
            if (!root.draggingFxVol) {
                root.draftFxVol = SettingsService.soundVolume;
            }
        }
    }

    // ========================================================================
    // Card 1: PipeWire Output Devices & Master Volume (0% idle CPU at rest)
    // ========================================================================
    BentoCard {
        objectName: "snd-output"
        pad: 10
        spacing: Theme.space2

        UiText {
            role: "micro"
            font.weight: Font.DemiBold
            text: Strings.settingsSectionOutputAudio.toUpperCase()
            color: Theme.textMuted
        }

        // Selectable PipeWire output devices (speakers, Bluetooth, HDMI)
        Column {
            width: parent.width
            spacing: 4

            Repeater {
                model: AudioService.outputSinks

                delegate: Rectangle {
                    id: sinkRow
                    required property var modelData
                    readonly property bool isDefault: Boolean(modelData && modelData.isDefault)

                    width: parent.width
                    height: 36
                    radius: Theme.bentoRowRadius
                    color: isDefault ? Theme.accentSubtle : Theme.surfaceSecondary
                    border.width: Theme.borderWidth
                    border.color: isDefault ? Theme.accentBorder : Theme.railModuleBorder

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                    Behavior on border.color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    StateOverlay {
                        hovered: !sinkRow.isDefault && sinkMouse.containsMouse
                        pressed: sinkMouse.pressed
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: defBadge.visible ? defBadge.left : parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: sinkRow.modelData && sinkRow.modelData.isBluetooth ? "bluetooth-connected" : "volume-2"
                            size: 14
                            color: sinkRow.isDefault ? Theme.accent : Theme.textSecondary
                        }

                        UiText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 22
                            role: "body"
                            font.weight: sinkRow.isDefault ? Font.DemiBold : Font.Medium
                            text: sinkRow.modelData ? sinkRow.modelData.description : ""
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        id: defBadge
                        visible: sinkRow.isDefault
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        height: 18
                        implicitWidth: defTxt.implicitWidth + 10
                        radius: 4
                        color: Theme.accentSubtle
                        border.width: Theme.borderWidth
                        border.color: Theme.accentBorder

                        UiText {
                            id: defTxt
                            anchors.centerIn: parent
                            role: "micro"
                            font.weight: Font.DemiBold
                            text: Strings.settingsAudioDefaultBadge
                            color: Theme.accent
                        }
                    }

                    MouseArea {
                        id: sinkMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: sinkRow.isDefault ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: {
                            if (!sinkRow.isDefault && sinkRow.modelData && sinkRow.modelData.name) {
                                AudioService.setDefaultSink(sinkRow.modelData.name);
                            }
                        }
                    }
                }
            }

            UiText {
                visible: AudioService.outputSinks.length === 0
                role: "caption"
                text: AudioService.available ? (AudioService.sinkName || "PipeWire") : Strings.settingsAudioUnavailable
                color: Theme.textMuted
            }
        }

        // Master output volume slider
        SettingsRow {
            objectName: "snd-volume"
            showDivider: true
            title: Strings.settingsAudioVolumeLabel

            Row {
                spacing: 8
                opacity: AudioService.available ? 1.0 : 0.4

                Item {
                    id: outVolTrack
                    width: 150
                    height: 20
                    anchors.verticalCenter: parent.verticalCenter

                    readonly property real ratio: Math.max(0, Math.min(1, AudioService.volume))

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 4
                        radius: 2
                        color: Theme.surfaceTrack

                        Rectangle {
                            width: Math.round(parent.width * outVolTrack.ratio)
                            height: parent.height
                            radius: 2
                            color: AudioService.muted ? Theme.textMuted : Theme.accent

                            Behavior on width {
                                enabled: !outVolMouse.pressed && Theme.motionEnabled
                                NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Item {
                        width: 10
                        height: 10
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, Math.round(parent.width * outVolTrack.ratio) - 5))

                        Behavior on x {
                            enabled: !outVolMouse.pressed && Theme.motionEnabled
                            NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 5
                            color: AudioService.muted ? Theme.textMuted : Theme.accent
                            transformOrigin: Item.Center
                            scale: Theme.motionEnabled && outVolMouse.enabled
                                ? (outVolMouse.pressed ? 1.32 : (outVolMouse.containsMouse ? 1.18 : 1.0))
                                : 1.0

                            Behavior on scale {
                                NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    MouseArea {
                        id: outVolMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        enabled: AudioService.available
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                        function updateFromX(mx) {
                            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                            AudioService.setVolume(Math.round(r * 100) / 100, false);
                        }
                        onPressed: function(mouse) { updateFromX(mouse.x); }
                        onPositionChanged: function(mouse) { if (pressed) updateFromX(mouse.x); }
                    }
                }

                UiText {
                    width: 40
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    role: "caption"
                    tabular: true
                    font.weight: Font.DemiBold
                    text: AudioService.volumePercent + "%"
                    color: AudioService.muted ? Theme.textMuted : Theme.textPrimary
                }
            }
        }

        // Mute toggle
        SettingsRow {
            showDivider: true
            title: Strings.settingsAudioMuteLabel

            KjSwitch {
                checked: AudioService.muted
                interactive: AudioService.available
                opacity: AudioService.available ? 1.0 : 0.45
                onToggled: AudioService.toggleMute(false)
            }
        }
    }

    // ========================================================================
    // Card 1b: PipeWire Input Devices (microphone), native Quickshell bindings
    // ========================================================================
    BentoCard {
        objectName: "snd-input"
        pad: 10
        spacing: Theme.space2

        UiText {
            role: "micro"
            font.weight: Font.DemiBold
            text: Strings.settingsSectionInputAudio.toUpperCase()
            color: Theme.textMuted
        }

        // Selectable PipeWire capture devices (internal mic, headset, USB)
        Column {
            width: parent.width
            spacing: 4

            Repeater {
                model: AudioService.inputSources

                delegate: Rectangle {
                    id: srcRow
                    required property var modelData
                    readonly property bool isDefault: Boolean(modelData && AudioService.source && modelData.id === AudioService.source.id)

                    width: parent.width
                    height: 36
                    radius: Theme.bentoRowRadius
                    color: isDefault ? Theme.accentSubtle : Theme.surfaceSecondary
                    border.width: Theme.borderWidth
                    border.color: isDefault ? Theme.accentBorder : Theme.railModuleBorder

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }
                    Behavior on border.color {
                        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                    }

                    StateOverlay {
                        hovered: !srcRow.isDefault && srcMouse.containsMouse
                        pressed: srcMouse.pressed
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: srcDefBadge.visible ? srcDefBadge.left : parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "mic"
                            size: 14
                            color: srcRow.isDefault ? Theme.accent : Theme.textSecondary
                        }

                        UiText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 22
                            role: "body"
                            font.weight: srcRow.isDefault ? Font.DemiBold : Font.Medium
                            text: srcRow.modelData ? (srcRow.modelData.description || srcRow.modelData.nickname || srcRow.modelData.name || "") : ""
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        id: srcDefBadge
                        visible: srcRow.isDefault
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        height: 18
                        implicitWidth: srcDefTxt.implicitWidth + 10
                        radius: 4
                        color: Theme.accentSubtle
                        border.width: Theme.borderWidth
                        border.color: Theme.accentBorder

                        UiText {
                            id: srcDefTxt
                            anchors.centerIn: parent
                            role: "micro"
                            font.weight: Font.DemiBold
                            text: Strings.settingsAudioDefaultBadge
                            color: Theme.accent
                        }
                    }

                    MouseArea {
                        id: srcMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: srcRow.isDefault ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: {
                            if (!srcRow.isDefault && srcRow.modelData) {
                                AudioService.setDefaultSource(srcRow.modelData);
                            }
                        }
                    }
                }
            }

            UiText {
                visible: AudioService.inputSources.length === 0
                role: "caption"
                text: Strings.settingsMicUnavailable
                color: Theme.textMuted
            }
        }

        // Microphone input volume slider
        SettingsRow {
            objectName: "snd-mic-volume"
            showDivider: true
            title: Strings.settingsMicVolumeLabel

            Row {
                spacing: 8
                opacity: AudioService.micAvailable ? 1.0 : 0.4

                Item {
                    id: micVolTrack
                    width: 150
                    height: 20
                    anchors.verticalCenter: parent.verticalCenter

                    readonly property real ratio: Math.max(0, Math.min(1, AudioService.micVolume))

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 4
                        radius: 2
                        color: Theme.surfaceTrack

                        Rectangle {
                            width: Math.round(parent.width * micVolTrack.ratio)
                            height: parent.height
                            radius: 2
                            color: AudioService.micMuted ? Theme.textMuted : Theme.accent

                            Behavior on width {
                                enabled: !micVolMouse.pressed && Theme.motionEnabled
                                NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Item {
                        width: 10
                        height: 10
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, Math.round(parent.width * micVolTrack.ratio) - 5))

                        Behavior on x {
                            enabled: !micVolMouse.pressed && Theme.motionEnabled
                            NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 5
                            color: AudioService.micMuted ? Theme.textMuted : Theme.accent
                            transformOrigin: Item.Center
                            scale: Theme.motionEnabled && micVolMouse.enabled
                                ? (micVolMouse.pressed ? 1.32 : (micVolMouse.containsMouse ? 1.18 : 1.0))
                                : 1.0

                            Behavior on scale {
                                NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    MouseArea {
                        id: micVolMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        enabled: AudioService.micAvailable
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                        function updateFromX(mx) {
                            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                            AudioService.setMicVolume(Math.round(r * 100) / 100);
                        }
                        onPressed: function(mouse) { updateFromX(mouse.x); }
                        onPositionChanged: function(mouse) { if (pressed) updateFromX(mouse.x); }
                    }
                }

                UiText {
                    width: 40
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    role: "caption"
                    tabular: true
                    font.weight: Font.DemiBold
                    text: AudioService.micVolumePercent + "%"
                    color: AudioService.micMuted ? Theme.textMuted : Theme.textPrimary
                }
            }
        }

        // Mute toggle
        SettingsRow {
            showDivider: true
            title: Strings.settingsMicMuteLabel

            KjSwitch {
                checked: AudioService.micMuted
                interactive: AudioService.micAvailable
                opacity: AudioService.micAvailable ? 1.0 : 0.45
                onToggled: AudioService.toggleMicMute()
            }
        }
    }

    // ========================================================================
    // Card 2: Per-Application Audio Mixer (volume, mute, & sink routing)
    // ========================================================================
    BentoCard {
        objectName: "snd-apps"
        pad: 10
        spacing: Theme.space2

        UiText {
            role: "micro"
            font.weight: Font.DemiBold
            text: Strings.settingsSectionAppMixer.toUpperCase()
            color: Theme.textMuted
        }

        UiText {
            visible: AudioService.appStreams.length === 0
            role: "caption"
            text: Strings.settingsAudioNoApps
            color: Theme.textMuted
        }

        Repeater {
            model: AudioService.appStreams

            delegate: Column {
                id: appStreamCol
                required property var modelData
                required property int index

                property int draftVol: modelData ? (modelData.volumePercent || 0) : 0
                property bool draggingVol: false

                onModelDataChanged: {
                    if (!draggingVol && modelData) {
                        draftVol = modelData.volumePercent || 0;
                    }
                }

                width: parent.width
                spacing: 6

                Rectangle {
                    visible: appStreamCol.index > 0
                    width: parent.width
                    height: Theme.borderWidth
                    color: Theme.railModuleBorder
                }

                // App icon + name + mute button + volume slider
                Item {
                    width: parent.width
                    height: Math.max(30, appLabelCol.implicitHeight)

                    Item {
                        id: setAppIcoSlot
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18

                        readonly property string resolvedIcon: (appStreamCol.modelData && appStreamCol.modelData.iconName)
                            ? Quickshell.iconPath(appStreamCol.modelData.iconName, true)
                            : ""

                        Image {
                            id: setAppImg
                            anchors.fill: parent
                            visible: setAppIcoSlot.resolvedIcon.length > 0 && status === Image.Ready
                            source: setAppIcoSlot.resolvedIcon
                            sourceSize: Qt.size(
                                Math.round(18 * (Screen.devicePixelRatio || 1)),
                                Math.round(18 * (Screen.devicePixelRatio || 1))
                            )
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }

                        Icon {
                            anchors.centerIn: parent
                            visible: !setAppImg.visible
                            name: "volume-2"
                            size: 14
                            color: Theme.textSecondary
                        }
                    }

                    Column {
                        id: appLabelCol
                        anchors.left: setAppIcoSlot.right
                        anchors.leftMargin: 8
                        anchors.right: appCtrlRow.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        UiText {
                            width: parent.width
                            role: "body"
                            font.weight: Font.Medium
                            text: appStreamCol.modelData ? appStreamCol.modelData.name : ""
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }

                        UiText {
                            visible: Boolean(appStreamCol.modelData && appStreamCol.modelData.mediaName)
                            width: parent.width
                            role: "micro"
                            text: appStreamCol.modelData ? appStreamCol.modelData.mediaName : ""
                            color: Theme.textMuted
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        id: appCtrlRow
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        // App mute toggle button
                        Rectangle {
                            readonly property bool isMuted: Boolean(appStreamCol.modelData && appStreamCol.modelData.muted)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24
                            radius: Theme.bentoRowRadius
                            color: isMuted ? Theme.dangerSubtle : Theme.surfaceSecondary
                            border.width: Theme.borderWidth
                            border.color: isMuted ? Theme.dangerBorder : Theme.railModuleBorder

                            StateOverlay {
                                hovered: appMuteMouse.containsMouse
                                pressed: appMuteMouse.pressed
                            }

                            Icon {
                                anchors.centerIn: parent
                                name: parent.isMuted ? "volume-x" : "volume-2"
                                size: 13
                                color: parent.isMuted ? Theme.danger : Theme.textSecondary
                            }

                            MouseArea {
                                id: appMuteMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (appStreamCol.modelData) {
                                        AudioService.setAppMute(appStreamCol.modelData.id, !appStreamCol.modelData.muted);
                                    }
                                }
                            }
                        }

                        // App volume slider (0-100%)
                        Item {
                            id: appVolTrack
                            width: 120
                            height: 20
                            anchors.verticalCenter: parent.verticalCenter

                            readonly property real ratio: Math.max(0, Math.min(1, appStreamCol.draftVol / 100.0))
                            readonly property bool isMuted: Boolean(appStreamCol.modelData && appStreamCol.modelData.muted)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: 4
                                radius: 2
                                color: Theme.surfaceTrack

                                Rectangle {
                                    width: Math.round(parent.width * appVolTrack.ratio)
                                    height: parent.height
                                    radius: 2
                                    color: appVolTrack.isMuted ? Theme.textMuted : Theme.accent
                                }
                            }

                            Rectangle {
                                width: 10
                                height: 10
                                radius: 5
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, Math.round(parent.width * appVolTrack.ratio) - 5))
                                color: appVolTrack.isMuted ? Theme.textMuted : Theme.accent
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                function updateFromX(mx) {
                                    const r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                                    appStreamCol.draftVol = Math.round(r * 100);
                                }
                                onPressed: function(mouse) {
                                    appStreamCol.draggingVol = true;
                                    updateFromX(mouse.x);
                                }
                                onPositionChanged: function(mouse) {
                                    if (pressed) updateFromX(mouse.x);
                                }
                                onReleased: {
                                    appStreamCol.draggingVol = false;
                                    if (appStreamCol.modelData) {
                                        AudioService.setAppVolume(appStreamCol.modelData.id, appStreamCol.draftVol);
                                    }
                                }
                            }
                        }

                        UiText {
                            width: 36
                            horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                            role: "caption"
                            tabular: true
                            font.weight: Font.DemiBold
                            text: appStreamCol.draftVol + "%"
                            color: (appStreamCol.modelData && appStreamCol.modelData.muted) ? Theme.textMuted : Theme.textPrimary
                        }
                    }
                }

                // Per-app output routing selector (shown when 2+ output sinks are available)
                Flow {
                    visible: AudioService.outputSinks.length > 1
                    width: parent.width
                    spacing: 4

                    UiText {
                        height: 22
                        verticalAlignment: Text.AlignVCenter
                        role: "micro"
                        text: Strings.settingsAudioRouteLabel + ":"
                        color: Theme.textMuted
                    }

                    Repeater {
                        model: AudioService.outputSinks

                        delegate: Rectangle {
                            id: routeChip
                            required property var modelData
                            readonly property bool active: Boolean(
                                appStreamCol.modelData && routeChip.modelData
                                && appStreamCol.modelData.sinkName === routeChip.modelData.name
                            )

                            height: 22
                            implicitWidth: Math.min(200, routeTxt.implicitWidth + 12)
                            radius: 5
                            color: active ? Theme.accentSubtle : Theme.surfaceSecondary
                            border.width: Theme.borderWidth
                            border.color: active ? Theme.accentBorder : Theme.railModuleBorder

                            StateOverlay {
                                hovered: !routeChip.active && routeMouse.containsMouse
                                pressed: routeMouse.pressed
                            }

                            UiText {
                                id: routeTxt
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                role: "micro"
                                font.weight: routeChip.active ? Font.DemiBold : Font.Normal
                                text: routeChip.modelData ? (routeChip.modelData.shortLabel || routeChip.modelData.description) : ""
                                color: routeChip.active ? Theme.accent : Theme.textSecondary
                                elide: Text.ElideRight
                            }

                            MouseArea {
                                id: routeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: routeChip.active ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: {
                                    if (!routeChip.active && appStreamCol.modelData && routeChip.modelData) {
                                        AudioService.moveAppToSink(appStreamCol.modelData.id, routeChip.modelData.name);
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
    // Card 3: Shell System Sounds (Lo-fi Ceramic cues + interactive preview)
    // ========================================================================
    BentoCard {
        pad: 10
        spacing: Theme.space2

        UiText {
            role: "micro"
            font.weight: Font.DemiBold
            text: Strings.settingsSectionSystemSounds.toUpperCase()
            color: Theme.textMuted
        }

        // Master enable switch
        SettingsRow {
            objectName: "snd-system"
            title: Strings.settingsSoundsMasterLabel
            description: Strings.settingsSoundsMasterDesc

            KjSwitch {
                checked: SettingsService.systemSoundsEnabled
                onToggled: function(nextVal) {
                    SettingsService.setSystemSoundsEnabled(nextVal);
                }
            }
        }

        // Sound effects volume slider
        SettingsRow {
            objectName: "snd-fx-vol"
            showDivider: true
            title: Strings.settingsSoundsVolLabel

            Row {
                spacing: 8
                opacity: SettingsService.systemSoundsEnabled ? 1.0 : 0.4

                Item {
                    id: fxVolTrack
                    width: 150
                    height: 20
                    anchors.verticalCenter: parent.verticalCenter

                    readonly property real ratio: Math.max(0, Math.min(1, (root.draftFxVol - 0.1) / 0.9))

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 4
                        radius: 2
                        color: Theme.surfaceTrack

                        Rectangle {
                            width: Math.round(parent.width * fxVolTrack.ratio)
                            height: parent.height
                            radius: 2
                            color: Theme.accent

                            Behavior on width {
                                enabled: !fxVolMouse.pressed && Theme.motionEnabled
                                NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Item {
                        width: 10
                        height: 10
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, Math.round(parent.width * fxVolTrack.ratio) - 5))

                        Behavior on x {
                            enabled: !fxVolMouse.pressed && Theme.motionEnabled
                            NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 5
                            color: Theme.accent
                            transformOrigin: Item.Center
                            scale: Theme.motionEnabled && fxVolMouse.enabled
                                ? (fxVolMouse.pressed ? 1.32 : (fxVolMouse.containsMouse ? 1.18 : 1.0))
                                : 1.0

                            Behavior on scale {
                                NumberAnimation { duration: Theme.animThumb; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    MouseArea {
                        id: fxVolMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        enabled: SettingsService.systemSoundsEnabled
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                        function updateFromX(mx) {
                            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                            root.draftFxVol = Math.round((0.1 + r * 0.9) * 100) / 100;
                        }
                        onPressed: function(mouse) {
                            root.draggingFxVol = true;
                            updateFromX(mouse.x);
                        }
                        onPositionChanged: function(mouse) {
                            if (pressed) updateFromX(mouse.x);
                        }
                        onReleased: {
                            root.draggingFxVol = false;
                            SettingsService.setSoundVolume(root.draftFxVol);
                            SoundService.play("notify", true);
                        }
                        onCanceled: {
                            root.draggingFxVol = false;
                            root.draftFxVol = SettingsService.soundVolume;
                        }
                    }
                }

                UiText {
                    width: 40
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                    role: "caption"
                    tabular: true
                    font.weight: Font.DemiBold
                    text: Math.round(root.draftFxVol * 100) + "%"
                    color: Theme.textPrimary
                }
            }
        }

        // Capture & Recording cues toggle
        SettingsRow {
            showDivider: true
            title: Strings.settingsSoundsCaptureLabel
            description: Strings.settingsSoundsCaptureDesc

            KjSwitch {
                checked: SettingsService.soundCapture
                interactive: SettingsService.systemSoundsEnabled
                opacity: SettingsService.systemSoundsEnabled ? 1.0 : 0.45
                onToggled: function(nextVal) {
                    SettingsService.setSoundCapture(nextVal);
                }
            }
        }

        // Notifications & Alerts cues toggle
        SettingsRow {
            showDivider: true
            title: Strings.settingsSoundsNotifLabel
            description: Strings.settingsSoundsNotifDesc

            KjSwitch {
                checked: SettingsService.soundNotifications
                interactive: SettingsService.systemSoundsEnabled
                opacity: SettingsService.systemSoundsEnabled ? 1.0 : 0.45
                onToggled: function(nextVal) {
                    SettingsService.setSoundNotifications(nextVal);
                }
            }
        }

        // Interactive Sound Preview chips
        Column {
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: Theme.borderWidth
                color: Theme.railModuleBorder
            }

            UiText {
                role: "body"
                text: Strings.settingsSoundsPreviewLabel
                color: Theme.textPrimary
            }

            Flow {
                width: parent.width
                spacing: 6

                Repeater {
                    model: [
                        { key: "shutter",   label: Strings.settingsSoundShutter,  icon: "crop" },
                        { key: "rec-start", label: Strings.settingsSoundRecStart, icon: "film" },
                        { key: "rec-stop",  label: Strings.settingsSoundRecStop,  icon: "square" },
                        { key: "notify",    label: Strings.settingsSoundNotify,   icon: "bell" },
                        { key: "alert",     label: Strings.settingsSoundAlert,    icon: "alert-circle" }
                    ]

                    delegate: Rectangle {
                        id: previewChip
                        required property var modelData
                        height: 26
                        implicitWidth: chipRow.implicitWidth + 16
                        radius: Theme.bentoRowRadius
                        color: Theme.surfaceSecondary
                        border.width: Theme.borderWidth
                        border.color: chipMouse.containsMouse ? Theme.accentBorder : Theme.railModuleBorder

                        Behavior on border.color {
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        StateOverlay {
                            hovered: chipMouse.containsMouse
                            pressed: chipMouse.pressed
                        }

                        transformOrigin: Item.Center
                        scale: chipMouse.pressed ? Theme.pressScaleButton : 1.0
                        Behavior on scale {
                            NumberAnimation { duration: Theme.animPress; easing.type: Easing.OutCubic }
                        }

                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 6

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: previewChip.modelData.icon
                                size: 12
                                color: chipMouse.containsMouse ? Theme.accent : Theme.textSecondary
                            }

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "caption"
                                font.weight: Font.Medium
                                text: previewChip.modelData.label
                                color: Theme.textPrimary
                            }
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SoundService.play(previewChip.modelData.key, true)
                        }
                    }
                }
            }
        }
    }
}
