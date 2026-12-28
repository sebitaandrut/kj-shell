import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../../theme"
import "../../i18n"
import "../../services"
import "../ui"

// Lazy Ceramic Coral System Monitor popover (0 RAM/CPU when closed; GPU-accelerated sparklines).
Loader {
    id: monitorPopoverLoader

    readonly property bool isOpen: ControlCenterService.activePopover === "monitor"
    property bool closing: false

    active: isOpen || closing
    sourceComponent: monitorPopoverComponent

    onIsOpenChanged: {
        if (isOpen) {
            closing = false;
            if (item && item.playEnter) {
                item.playEnter();
            }
        } else if (ControlCenterService.activePopover.length > 0) {
            closing = false;
        } else if (item && item.playExit) {
            closing = true;
            item.playExit();
        }
    }

    Component {
        id: monitorPopoverComponent

        PanelWindow {
            id: popWin

            readonly property int cpuTemp: SystemMonitorService.cpuTemp
            readonly property int gpuTemp: SystemMonitorService.gpuTemp
            readonly property int peakTemp: Math.max(cpuTemp, gpuTemp)
            readonly property color peakTempColor: peakTemp >= 85
                ? Theme.danger
                : (peakTemp >= 75 ? Theme.warning : Theme.success)

            function playEnter() {
                exitAnim.stop();
                bentoCol.opacity = Theme.motionEnabled ? 0.0 : 1.0;
                popoverCard.contentAnimY = Theme.motionEnabled ? -4 : 0;
                enterAnim.restart();
                keyHandler.forceActiveFocus();
            }

            function playExit() {
                enterAnim.stop();
                exitAnim.restart();
            }

            function buildSparkPoints(arr, maxVal, w, h) {
                const out = [];
                if (!arr || arr.length < 2) {
                    return out;
                }
                const cap = Math.max(1, maxVal);
                const count = arr.length;
                for (let i = 0; i < count; ++i) {
                    const x = (i / (count - 1)) * w;
                    const norm = Math.max(0, Math.min(1, Number(arr[i]) / cap));
                    const y = h - 2 - (norm * (h - 4));
                    out.push(Qt.point(x, y));
                }
                return out;
            }

            Component.onCompleted: playEnter()

            anchors {
                top: true
                right: true
            }

            margins {
                top: Theme.popoverTopOffset - 8
                right: Theme.barSideMargin
            }

            implicitWidth: 344
            implicitHeight: Math.max(160, bentoCol.implicitHeight + (Theme.bentoPadding * 2)) + 8
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"

            WlrLayershell.namespace: "kj-popover"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: monitorPopoverLoader.isOpen
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            Item {
                id: keyHandler
                focus: true
                Keys.onEscapePressed: ControlCenterService.hide()
            }

            SurfaceCard {
                id: popoverCard
                bento: true
                x: 0
                y: 8
                width: parent.width
                height: parent.height - 8

                property real animY: Theme.motionEnabled ? -8 : 0
                property real contentAnimY: Theme.motionEnabled ? -4 : 0
                transform: Translate { y: popoverCard.animY }
                opacity: Theme.motionEnabled ? Theme.animBlurOpacityFloor : 1.0

                // Uniform Two-Phase Peel animation shared across all island popovers
                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation {
                        target: popoverCard; property: "animY"
                        from: Theme.motionEnabled ? -8 : 0; to: 0
                        duration: Theme.animPopoverIn
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: popoverCard; property: "opacity"
                        from: Theme.motionEnabled ? Theme.animBlurOpacityFloor : 1.0; to: 1.0
                        duration: Theme.animOpacityIn
                        easing.type: Easing.OutCubic
                    }
                    SequentialAnimation {
                        PauseAnimation { duration: Theme.motionLevel === "spring" ? 25 : 0 }
                        ParallelAnimation {
                            NumberAnimation {
                                target: bentoCol; property: "opacity"
                                from: Theme.motionEnabled ? 0.0 : 1.0; to: 1.0
                                duration: Theme.motionEnabled ? Math.round(130 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: popoverCard; property: "contentAnimY"
                                from: Theme.motionEnabled ? -4 : 0; to: 0
                                duration: Theme.motionEnabled ? Math.round(140 * Theme.motionScale) : 0
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                ParallelAnimation {
                    id: exitAnim
                    onFinished: monitorPopoverLoader.closing = false
                    NumberAnimation {
                        target: bentoCol; property: "opacity"
                        to: 0.0; duration: Theme.motionEnabled ? Math.round(65 * Theme.motionScale) : 0
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: popoverCard; property: "contentAnimY"
                        to: -4; duration: Theme.motionEnabled ? Math.round(65 * Theme.motionScale) : 0
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: popoverCard; property: "animY"
                        to: -6; duration: Theme.motionEnabled ? Math.round(105 * Theme.motionScale) : 0
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: popoverCard; property: "opacity"
                        to: 0.0; duration: Theme.motionEnabled ? Math.round(105 * Theme.motionScale) : 0
                        easing.type: Easing.InCubic
                    }
                }

                Column {
                    id: bentoCol
                    opacity: Theme.motionEnabled ? 0.0 : 1.0
                    transform: Translate { y: popoverCard.contentAnimY }
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.bentoPadding
                    spacing: Theme.bentoSpacing

                    // Card 1: Clean architectural header
                    BentoCard {
                        pad: 9

                        Row {
                            width: parent.width
                            spacing: 7

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "activity"
                                size: 15
                                color: Theme.accent
                            }

                            UiText {
                                anchors.verticalCenter: parent.verticalCenter
                                role: "title"
                                font.weight: Font.DemiBold
                                text: Strings.monitorTitle
                                color: Theme.textPrimary
                            }
                        }
                    }

                    // Card 2: 2x2 Ceramic Coral Metrics Grid (read-only telemetry, zero false click hover)
                    BentoCard {
                        pad: 8

                        Grid {
                            width: parent.width
                            columns: 2
                            columnSpacing: 6
                            rowSpacing: 6

                            readonly property real tileW: Math.floor((width - 6) / 2)

                            // 1. CPU + live GPU sparkline
                            Rectangle {
                                width: parent.tileW
                                height: 92
                                radius: Theme.radiusControl
                                color: Theme.surfaceSecondary

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 4

                                    Item {
                                        width: parent.width
                                        height: 14

                                        Row {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 4

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                name: "cpu"
                                                size: 12
                                                color: Theme.accent
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                role: "micro"
                                                font.weight: Font.DemiBold
                                                text: Strings.monitorCpu.toUpperCase()
                                                color: Theme.textMuted
                                            }
                                        }

                                        UiText {
                                            visible: SystemMonitorService.cpuGhz > 0
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            tabular: true
                                            text: SystemMonitorService.cpuGhz.toFixed(1) + " GHz"
                                            color: Theme.textSecondary
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: cpuPctText.implicitHeight

                                        UiText {
                                            id: cpuPctText
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "title"
                                            font.pointSize: 13.5
                                            font.weight: Font.DemiBold
                                            tabular: true
                                            text: SystemMonitorService.cpuPct + "%"
                                            color: Theme.textPrimary
                                        }

                                        UiText {
                                            visible: SystemMonitorService.threads > 0
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            tabular: true
                                            text: SystemMonitorService.threads + " " + Strings.monitorThreads
                                            color: Theme.textMuted
                                        }
                                    }

                                    Shape {
                                        id: cpuSpark
                                        width: parent.width
                                        height: 24
                                        preferredRendererType: Shape.CurveRenderer

                                        ShapePath {
                                            strokeColor: Theme.accent
                                            strokeWidth: 1.75
                                            fillColor: "transparent"
                                            capStyle: ShapePath.RoundCap
                                            joinStyle: ShapePath.RoundJoin

                                            PathPolyline {
                                                path: popWin.buildSparkPoints(
                                                    SystemMonitorService.cpuHistory,
                                                    100,
                                                    cpuSpark.width,
                                                    cpuSpark.height
                                                )
                                            }
                                        }
                                    }
                                }
                            }

                            // 2. Memory (with memory-stick icon + progress bar)
                            Rectangle {
                                width: parent.tileW
                                height: 92
                                radius: Theme.radiusControl
                                color: Theme.surfaceSecondary

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 4

                                    Item {
                                        width: parent.width
                                        height: 14

                                        Row {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 4

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                name: "memory-stick"
                                                size: 12
                                                color: Theme.accent
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                role: "micro"
                                                font.weight: Font.DemiBold
                                                text: Strings.monitorMemory.toUpperCase()
                                                color: Theme.textMuted
                                            }
                                        }

                                        UiText {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            tabular: true
                                            text: SystemMonitorService.ramPct + "%"
                                            color: Theme.textSecondary
                                        }
                                    }

                                    Row {
                                        spacing: 3

                                        UiText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "title"
                                            font.pointSize: 13.5
                                            font.weight: Font.DemiBold
                                            tabular: true
                                            text: SystemMonitorService.ramUsedGib.toFixed(1)
                                            color: Theme.textPrimary
                                        }

                                        UiText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            tabular: true
                                            text: "/ " + SystemMonitorService.ramTotalGib.toFixed(1) + " GiB"
                                            color: Theme.textSecondary
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 24

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.bottomMargin: 4
                                            height: 4
                                            radius: 2
                                            color: Theme.surfaceTrack

                                            Rectangle {
                                                width: Math.round(parent.width * (SystemMonitorService.ramPct / 100.0))
                                                height: parent.height
                                                radius: 2
                                                color: Theme.accent

                                                Behavior on width {
                                                    enabled: Theme.motionEnabled
                                                    NumberAnimation { duration: Theme.animTabSwitch; easing.type: Easing.OutCubic }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // 3. Temperature (CPU + GPU with subtle 5x5 ceramic status LED)
                            Rectangle {
                                width: parent.tileW
                                height: 92
                                radius: Theme.radiusControl
                                color: Theme.surfaceSecondary

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 4

                                    Item {
                                        width: parent.width
                                        height: 14

                                        Row {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 4

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.verticalCenterOffset: -1
                                                name: "thermometer"
                                                size: 12
                                                color: popWin.peakTemp >= 75 ? popWin.peakTempColor : Theme.accent
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                role: "micro"
                                                font.weight: Font.DemiBold
                                                text: Strings.monitorTemperature.toUpperCase()
                                                color: Theme.textMuted
                                            }
                                        }

                                        Item {
                                            visible: popWin.peakTemp >= 0
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.verticalCenterOffset: -1
                                            width: 14
                                            height: 14

                                            // Subtle GPU breathing halo (0% idle CPU: only exists while popover is open)
                                            Rectangle {
                                                id: tempHalo
                                                anchors.centerIn: parent
                                                width: 14
                                                height: 14
                                                radius: 7
                                                color: popWin.peakTempColor
                                                opacity: Theme.motionEnabled ? 0.14 : 0.16
                                                scale: 1.0

                                                SequentialAnimation {
                                                    running: monitorPopoverLoader.isOpen && Theme.motionEnabled
                                                    loops: Animation.Infinite

                                                    ParallelAnimation {
                                                        NumberAnimation {
                                                            target: tempHalo
                                                            property: "scale"
                                                            from: 0.82
                                                            to: 1.18
                                                            duration: popWin.peakTemp >= 75 ? 700 : 1150
                                                            easing.type: Easing.InOutSine
                                                        }
                                                        NumberAnimation {
                                                            target: tempHalo
                                                            property: "opacity"
                                                            from: 0.12
                                                            to: 0.30
                                                            duration: popWin.peakTemp >= 75 ? 700 : 1150
                                                            easing.type: Easing.InOutSine
                                                        }
                                                    }

                                                    ParallelAnimation {
                                                        NumberAnimation {
                                                            target: tempHalo
                                                            property: "scale"
                                                            from: 1.18
                                                            to: 0.82
                                                            duration: popWin.peakTemp >= 75 ? 700 : 1150
                                                            easing.type: Easing.InOutSine
                                                        }
                                                        NumberAnimation {
                                                            target: tempHalo
                                                            property: "opacity"
                                                            from: 0.30
                                                            to: 0.12
                                                            duration: popWin.peakTemp >= 75 ? 700 : 1150
                                                            easing.type: Easing.InOutSine
                                                        }
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 6
                                                height: 6
                                                radius: 3
                                                color: popWin.peakTempColor
                                            }
                                        }
                                    }

                                    Row {
                                        width: parent.width
                                        spacing: 8

                                        UiText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "title"
                                            font.pointSize: 13.5
                                            font.weight: Font.DemiBold
                                            tabular: true
                                            text: popWin.cpuTemp >= 0 ? (popWin.cpuTemp + "°C") : "--"
                                            color: Theme.textPrimary
                                        }

                                        Row {
                                            visible: popWin.gpuTemp >= 0
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.verticalCenterOffset: -1
                                                name: "thermometer"
                                                size: 11
                                                color: Theme.textMuted
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                role: "micro"
                                                tabular: true
                                                text: "GPU " + popWin.gpuTemp + "°"
                                                color: Theme.textSecondary
                                            }
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 24

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.bottomMargin: 4
                                            height: 4
                                            radius: 2
                                            color: Theme.surfaceTrack

                                            Rectangle {
                                                width: Math.round(parent.width * Math.max(0, Math.min(1, popWin.peakTemp / 100.0)))
                                                height: parent.height
                                                radius: 2
                                                color: popWin.peakTemp >= 75 ? popWin.peakTempColor : Theme.accent

                                                Behavior on width {
                                                    enabled: Theme.motionEnabled
                                                    NumberAnimation { duration: Theme.animTabSwitch; easing.type: Easing.OutCubic }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // 4. Network speed + live GPU sparkline
                            Rectangle {
                                width: parent.tileW
                                height: 92
                                radius: Theme.radiusControl
                                color: Theme.surfaceSecondary

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 3

                                    Item {
                                        width: parent.width
                                        height: 14

                                        Row {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 4

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                name: "network"
                                                size: 12
                                                color: Theme.accent
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                role: "micro"
                                                font.weight: Font.DemiBold
                                                text: Strings.monitorNetwork.toUpperCase()
                                                color: Theme.textMuted
                                            }
                                        }

                                        UiText {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            text: SystemMonitorService.netIface
                                            color: Theme.textMuted
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 16

                                        UiText {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            text: Strings.monitorDownload
                                            color: Theme.textSecondary
                                        }

                                        UiText {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "caption"
                                            tabular: true
                                            font.weight: Font.DemiBold
                                            text: SystemMonitorService.formatSpeed(SystemMonitorService.netDownBps, false)
                                            color: Theme.accent
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 16

                                        UiText {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            text: Strings.monitorUpload
                                            color: Theme.textSecondary
                                        }

                                        UiText {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "caption"
                                            tabular: true
                                            font.weight: Font.Medium
                                            text: SystemMonitorService.formatSpeed(SystemMonitorService.netUpBps, false)
                                            color: Theme.textPrimary
                                        }
                                    }

                                    Shape {
                                        id: netSpark
                                        width: parent.width
                                        height: 18
                                        preferredRendererType: Shape.CurveRenderer

                                        readonly property real maxNet: {
                                            const arr = SystemMonitorService.netHistory || [];
                                            let m = 256 * 1024;
                                            for (let i = 0; i < arr.length; ++i) {
                                                if (arr[i] > m) m = arr[i];
                                            }
                                            return m;
                                        }

                                        ShapePath {
                                            strokeColor: Theme.accent
                                            strokeWidth: 1.5
                                            fillColor: "transparent"
                                            capStyle: ShapePath.RoundCap
                                            joinStyle: ShapePath.RoundJoin

                                            PathPolyline {
                                                path: popWin.buildSparkPoints(
                                                    SystemMonitorService.netHistory,
                                                    netSpark.maxNet,
                                                    netSpark.width,
                                                    netSpark.height
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Card 2b: Laptop Battery telemetry (automatically hidden on desktops)
                    BentoCard {
                        id: batteryCard
                        visible: SystemMonitorService.batteryPresent
                        pad: 9
                        spacing: 6

                        readonly property color batAccent: SystemMonitorService.batteryCharging
                            ? Theme.success
                            : (SystemMonitorService.batteryCritical
                                ? Theme.danger
                                : (SystemMonitorService.batteryLow ? Theme.warning : Theme.accent))
                        readonly property string batStatusLabel: {
                            if (SystemMonitorService.batteryStatus === "charging") return Strings.monitorBatteryCharging;
                            if (SystemMonitorService.batteryStatus === "discharging") return Strings.monitorBatteryDischarging;
                            if (SystemMonitorService.batteryStatus === "full") return Strings.monitorBatteryFull;
                            if (SystemMonitorService.batteryStatus === "plugged") return Strings.monitorBatteryPlugged;
                            return "";
                        }
                        readonly property string batTimeStr: SystemMonitorService.formatBatteryTime(SystemMonitorService.batteryMinutesLeft)

                        Item {
                            width: parent.width
                            height: 14

                            Row {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: SystemMonitorService.batteryIconName
                                    size: 13
                                    color: batteryCard.batAccent
                                }

                                UiText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    role: "micro"
                                    font.weight: Font.DemiBold
                                    text: Strings.monitorBattery.toUpperCase()
                                    color: Theme.textMuted
                                }
                            }

                            UiText {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                role: "micro"
                                tabular: true
                                text: {
                                    const st = batteryCard.batStatusLabel;
                                    const tm = batteryCard.batTimeStr;
                                    if (st.length > 0 && tm.length > 0) return st + " · " + tm;
                                    return st;
                                }
                                color: Theme.textSecondary
                            }
                        }

                        Item {
                            width: parent.width
                            height: 22

                            UiText {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                role: "title"
                                tabular: true
                                font.weight: Font.DemiBold
                                text: SystemMonitorService.batteryPercent + "%"
                                color: SystemMonitorService.batteryCritical ? Theme.danger : Theme.textPrimary
                            }

                            UiText {
                                visible: SystemMonitorService.batteryWatts > 0.1
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                role: "micro"
                                tabular: true
                                text: SystemMonitorService.batteryWatts.toFixed(1) + " W"
                                color: Theme.textMuted
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 4
                            radius: 2
                            color: Theme.surfaceTrack

                            Rectangle {
                                width: Math.round(parent.width * Math.max(0, Math.min(1, SystemMonitorService.batteryPercent / 100.0)))
                                height: parent.height
                                radius: 2
                                color: batteryCard.batAccent
                            }
                        }

                        // Power profile (power-profiles-daemon over D-Bus via Quickshell UPower; event-driven, no polling)
                        SegmentedControl {
                            width: parent.width
                            fillWidth: true
                            controlHeight: 24
                            textRole: "micro"
                            model: {
                                const list = [
                                    { value: PowerProfile.PowerSaver, label: Strings.monitorPowerSaver },
                                    { value: PowerProfile.Balanced, label: Strings.monitorPowerBalanced }
                                ];
                                if (PowerProfiles.hasPerformanceProfile) {
                                    list.push({ value: PowerProfile.Performance, label: Strings.monitorPowerPerformance });
                                }
                                return list;
                            }
                            currentValue: PowerProfiles.profile
                            onSelected: function(value) { PowerProfiles.profile = value; }
                        }
                    }

                    // Card 3: Top 3 Active Processes
                    BentoCard {
                        visible: SystemMonitorService.topProcs.length > 0
                        pad: 9
                        spacing: 4

                        UiText {
                            role: "micro"
                            font.weight: Font.DemiBold
                            text: Strings.monitorTopProcesses.toUpperCase()
                            color: Theme.textMuted
                        }

                        Repeater {
                            model: SystemMonitorService.topProcs

                            delegate: Item {
                                id: procRow
                                required property var modelData
                                width: parent.width
                                height: 22

                                UiText {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 6
                                    anchors.right: procStatsRow.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    role: "caption"
                                    font.weight: Font.Medium
                                    text: procRow.modelData ? procRow.modelData.name : ""
                                    color: Theme.textPrimary
                                    elide: Text.ElideRight
                                }

                                Row {
                                    id: procStatsRow
                                    anchors.right: parent.right
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10

                                    UiText {
                                        width: 40
                                        horizontalAlignment: Text.AlignRight
                                        role: "micro"
                                        tabular: true
                                        font.weight: Font.DemiBold
                                        text: procRow.modelData ? (procRow.modelData.cpuPct.toFixed(1) + "%") : ""
                                        color: Theme.accent
                                    }

                                    UiText {
                                        width: 54
                                        horizontalAlignment: Text.AlignRight
                                        role: "micro"
                                        tabular: true
                                        text: procRow.modelData ? SystemMonitorService.formatRamMb(procRow.modelData.ramMb) : ""
                                        color: Theme.textSecondary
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
