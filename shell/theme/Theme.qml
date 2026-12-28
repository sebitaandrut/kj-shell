pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Active theme variant: "light" | "dark"
    property string mode: "light"
    readonly property bool isDark: mode === "dark"

    readonly property url defaultWallpaper: isDark
        ? Qt.resolvedUrl("../assets/wallpapers/Glass_Clean_Dark_QHD.png")
        : Qt.resolvedUrl("../assets/wallpapers/Glass_Clean_Light_QHD.png")

    // User-picked wallpaper (absolute path, set by SettingsService). Empty = bundled light/dark default.
    property string customWallpaper: ""
    // Set by WallpaperLayer when the custom image cannot be decoded (moved/deleted): fall back to the default
    property bool customWallpaperBroken: false
    readonly property url wallpaper: (customWallpaper.length > 0 && !customWallpaperBroken)
        ? root.fileUrl(customWallpaper)
        : defaultWallpaper

    function fileUrl(path) {
        // encodeURI leaves '#' and '?' alone, which would end the path early
        return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    function setCustomWallpaper(path) {
        customWallpaperBroken = false;
        customWallpaper = path || "";
    }

    readonly property string configDir: (Quickshell.env("HOME") || "") + "/.config/kj-shell"
    readonly property string themeFilePath: configDir + "/theme"
    readonly property string sharedThemeFilePath: "/var/cache/kj-shell/theme"
    property bool _userThemeLoaded: false

    // Umbriel compositor window border colors (#RRGGBBAA), synced live via native IPC

    property FileView themeFile: FileView {
        path: root.themeFilePath
        preload: true
        blockWrites: true
        atomicWrites: true
        printErrors: false

        onLoaded: {
            const saved = (text() || "").trim().toLowerCase();
            if (saved === "light" || saved === "dark") {
                root._userThemeLoaded = true;
                root.mode = saved;
            }
        }
    }

    // Shared theme state for greetd (written in-place by desktop user, read by greeter)
    property FileView sharedThemeFile: FileView {
        path: root.sharedThemeFilePath
        preload: true
        blockWrites: true
        atomicWrites: false
        printErrors: false

        onLoaded: {
            if (root._userThemeLoaded) {
                return;
            }
            const saved = (text() || "").trim().toLowerCase();
            if (saved === "light" || saved === "dark") {
                root.mode = saved;
            }
        }
    }

    property Process ensureDirProcess: Process {
        command: ["mkdir", "-p", root.configDir]
        onExited: function(exitCode) {
            if (exitCode === 0) {
                root.themeFile.setText(root.mode + "\n");
            }
            root.sharedThemeFile.setText(root.mode + "\n");
        }
    }

    readonly property string themeSyncPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-theme-sync";
    }

    property Process umbrielChromeProcess: Process {}

    function syncUmbrielBorders() {
        if (umbrielChromeProcess.running) {
            umbrielChromeProcess.running = false;
        }
        umbrielChromeProcess.command = [
            root.themeSyncPath, "sync-umbriel", "--mode", root.mode
        ];
        umbrielChromeProcess.running = true;
    }

    onIsDarkChanged: syncUmbrielBorders()
    Component.onCompleted: syncUmbrielBorders()

    function setMode(nextMode) {
        if (nextMode !== "light" && nextMode !== "dark") {
            return;
        }
        if (mode === nextMode) {
            return;
        }
        mode = nextMode;
        if (Quickshell.env("HOME")) {
            ensureDirProcess.running = true;
        }
    }

    function toggleMode() {
        setMode(isDark ? "light" : "dark");
    }

    // Ceramic Coral neutral monochrome palette (0% blue tint)
    readonly property color gray50: "#FFFFFF"
    readonly property color gray100: "#F7F7F7"
    readonly property color gray200: "#E8E8E8"
    readonly property color gray300: "#D6D6D6"
    readonly property color gray400: "#A0A0A0"
    readonly property color gray500: "#858585"
    readonly property color gray600: "#595959"
    readonly property color gray700: "#252525"
    readonly property color gray800: "#141414"

    // Surgical Industrial Coral accent (switches, sliders, progress bars, 3px sidebar marker, recording)
    readonly property color accent: isDark ? "#E55347" : "#DC4538"
    readonly property color accentHover: isDark ? "#EE675C" : "#C9392C"
    readonly property color accentSubtle: isDark
        ? Qt.rgba(229 / 255, 83 / 255, 71 / 255, 0.16)
        : Qt.rgba(220 / 255, 69 / 255, 56 / 255, 0.11)
    readonly property color accentBorder: isDark
        ? Qt.rgba(229 / 255, 83 / 255, 71 / 255, 0.34)
        : Qt.rgba(220 / 255, 69 / 255, 56 / 255, 0.28)
    readonly property color textOnAccent: "#FFFFFF"

    // Neutral Ceramic surfaces (opaque windows; soft-blur translucent popovers)
    readonly property color surfaceBase: isDark ? "#141414" : "#E8E8E8"
    readonly property color surfacePrimary: isDark ? "#1A1A1A" : "#F7F7F7"
    readonly property color surfaceCard: isDark ? "#1A1A1A" : "#FFFFFF"
    readonly property color surfaceTrack: isDark ? "#111111" : "#E2E2E2"

    readonly property color canvasBg: isDark ? "#141414" : "#F7F7F7"
    readonly property color surfaceFrosted: isDark
        ? Qt.rgba(26 / 255, 26 / 255, 26 / 255, 0.92)
        : Qt.rgba(247 / 255, 247 / 255, 247 / 255, 0.92)

    // Level 1 — Translucent outer shell for popovers & Alt+Tab (soft compositor blur)
    readonly property color railBg: isDark
        ? Qt.rgba(20 / 255, 20 / 255, 20 / 255, 0.88)
        : Qt.rgba(232 / 255, 232 / 255, 232 / 255, 0.86)
    // 100% opaque ceramic window chrome (zero background text bleed in SettingsWindow / FilesWindow)
    readonly property color windowBezelBg: surfaceBase
    readonly property color windowBezelBorder: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.09)
        : Qt.rgba(0.0, 0.0, 0.0, 0.12)
    readonly property color windowTitlePillBg: isDark ? "#1A1A1A" : "#FFFFFF"
    readonly property color windowControlFg: textSecondary
    // High-opacity neutral ceramic rail for TopBar (no compositor blur -> zero bleed from bright windows below)
    readonly property color barRailBg: isDark
        ? Qt.rgba(20 / 255, 20 / 255, 20 / 255, 0.96)
        : Qt.rgba(232 / 255, 232 / 255, 232 / 255, 0.96)

    // Level 2 — Elevated Bento cards & modules (tonal separation, no heavy nested borders)
    readonly property color railModuleBg: isDark ? "#1A1A1A" : "#FFFFFF"
    readonly property color railModuleBorder: borderHairline
    readonly property color borderHairline: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.065)
        : Qt.rgba(0.0, 0.0, 0.0, 0.075)
    readonly property color cardTopHighlight: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.05)
        : Qt.rgba(1.0, 1.0, 1.0, 0.70)

    // Level 3 — Subtle inner control surfaces & inputs
    readonly property color surfaceSecondary: isDark ? "#1F1F1F" : "#EFEFEF"

    // Level 4 — Physical light-consistent interaction tokens (zero RGB-to-black flash)
    readonly property color stateTint: isDark ? "#FFFFFF" : "#161616"
    readonly property real stateHoverOpacity: isDark ? 0.08 : 0.06
    readonly property real statePressOpacity: isDark ? 0.14 : 0.11
    readonly property real stateActiveHoverOpacity: 0.08
    readonly property real stateActivePressOpacity: 0.14

    readonly property color captureVeil: Qt.rgba(20 / 255, 20 / 255, 20 / 255, 0.55)
    readonly property color surfaceHover: isDark ? "#2C2C2C" : "#E4E4E4"
    // Ceramic active surface: neutral elevated #252525 in Dark, crisp white #FFFFFF in Light (zero heavy #181818 blocks)
    readonly property color surfaceActive: isDark ? "#252525" : "#FFFFFF"
    readonly property color borderActive: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.13)
        : "#DCDCDC"
    // Tactile ceramic active pill specifically for TopBar islands & buttons
    readonly property color barActiveBg: isDark ? "#252525" : "#E5E5E5"
    readonly property color barActiveBorder: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.13)
        : "#D4D4D4"
    readonly property color iconBadgeIdleBg: isDark ? "#262626" : "#E6E6E6"

    // Crisp neutral borders (0% blue)
    readonly property color borderSubtle: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.085)
        : Qt.rgba(0.0, 0.0, 0.0, 0.085)
    readonly property color borderHover: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.18)
        : Qt.rgba(0.0, 0.0, 0.0, 0.18)
    readonly property color borderFrosted: isDark
        ? Qt.rgba(1.0, 1.0, 1.0, 0.10)
        : Qt.rgba(0.0, 0.0, 0.0, 0.13)
    readonly property color borderStrong: isDark ? "#3A3A3A" : "#C4C4C4"

    // Semantic text tokens
    readonly property color textPrimary: isDark ? "#F2F2F2" : "#161616"
    readonly property color textSecondary: isDark ? "#A0A0A0" : "#595959"
    readonly property color textMuted: isDark ? "#6E6E6E" : "#858585"
    readonly property color textOnActive: isDark ? "#F2F2F2" : "#161616"
    readonly property color textOnActiveMuted: isDark ? "#A0A0A0" : "#595959"

    // Controlled semantic signage roles (error / warning)
    readonly property color danger: isDark ? "#F06565" : "#C92A2A"
    readonly property color dangerSubtle: isDark
        ? Qt.rgba(61 / 255, 36 / 255, 38 / 255, 0.90)
        : Qt.rgba(252 / 255, 236 / 255, 236 / 255, 0.90)
    readonly property color dangerBorder: isDark ? "#7A3538" : "#E59999"

    readonly property color warning: isDark ? "#F59F00" : "#C26D1F"
    readonly property color warningSubtle: isDark
        ? Qt.rgba(61 / 255, 49 / 255, 30 / 255, 0.90)
        : Qt.rgba(253 / 255, 243 / 255, 231 / 255, 0.90)
    readonly property color warningBorder: isDark ? "#7A5D24" : "#E6B88A"

    readonly property color success: isDark ? "#52C98A" : "#1F7A4C"
    readonly property color switchTrackOff: isDark ? "#2C2C2C" : "#D4D4D4"
    readonly property color successSubtle: isDark
        ? Qt.rgba(82 / 255, 201 / 255, 138 / 255, 0.13)
        : Qt.rgba(31 / 255, 122 / 255, 76 / 255, 0.10)
    readonly property color successBorder: isDark
        ? Qt.rgba(82 / 255, 201 / 255, 138 / 255, 0.28)
        : Qt.rgba(31 / 255, 122 / 255, 76 / 255, 0.24)

    // Calibrated atmospheric bicolor tokens (exclusively for WeatherIcon.qml)
    readonly property color weatherSun: isDark ? "#F59F00" : "#E67700"
    readonly property color weatherSunFill: isDark
        ? Qt.rgba(245 / 255, 159 / 255, 0, 0.22)
        : Qt.rgba(245 / 255, 159 / 255, 0, 0.18)
    readonly property color weatherCloud: isDark ? "#DCDCDC" : "#525252"
    readonly property color weatherCloudFill: isDark
        ? Qt.rgba(220 / 255, 220 / 255, 220 / 255, 0.16)
        : Qt.rgba(82 / 255, 82 / 255, 82 / 255, 0.14)
    readonly property color weatherRain: isDark ? "#74C0FC" : "#1C7ED6"
    readonly property color weatherBolt: isDark ? "#FFD43B" : "#E67700"
    readonly property color weatherMoon: isDark ? "#91A7FF" : "#4C6EF5"
    readonly property color weatherMoonFill: isDark
        ? Qt.rgba(145 / 255, 167 / 255, 255 / 255, 0.20)
        : Qt.rgba(76 / 255, 110 / 255, 245 / 255, 0.16)

    // Spatial scale (multiples of 4px)
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space6: 24

    // Modular shell geometry (40px single-line 3-island rail, formula-derived concentric radii & dynamic offsets)
    readonly property int barHeight: 44
    readonly property int barTopMargin: 8
    readonly property int barSideMargin: 14
    readonly property int barRailPadding: 6
    readonly property int barModuleHeight: barHeight - (barRailPadding * 2)          // 32
    readonly property int barModuleInnerPad: 3
    readonly property int barControlHeight: barModuleHeight - (barModuleInnerPad * 2) // 26
    readonly property int popoverTopOffset: barTopMargin + barHeight + space2        // 60
    readonly property int radiusRail: 16
    readonly property int radiusIsland: 14
    readonly property int radiusRailModule: radiusRail - barRailPadding              // 10
    readonly property int radiusRailControl: 6
    readonly property int radiusPanel: 16
    readonly property int bentoPadding: 6
    readonly property int bentoSpacing: 6
    readonly property int bentoCardRadius: radiusPanel - bentoPadding                // 10
    readonly property int bentoCardPadding: 8
    readonly property int bentoCardCompactPadding: 6
    readonly property int bentoRowRadius: 6                                          // 10 - 4
    readonly property int popoverControlCenterWidth: 304
    readonly property int radiusControl: 8
    readonly property int radiusSm: 6
    readonly property int barRadius: radiusControl
    readonly property int launcherWidth: 460
    readonly property int launcherMaxListHeight: 360
    readonly property int authCardWidth: 380
    readonly property int borderWidth: 1

    // Motion tokens (calibrated for high-refresh Wayland displays; 0 idle cost)
    // Scale multiplier: 1.6 (Slow) -> 1.25 (Relaxed) -> 1.0 (Normal) -> 0.6 (Fast) -> 0.0 (Instant)
    property real motionScale: 1.0
    readonly property string motionLevel: motionScale <= 0.01 ? "off" : (motionScale <= 0.65 ? "reduced" : "spring")
    readonly property bool motionEnabled: motionScale > 0.01

    function setAnimationSpeed(scaleVal) {
        const clamped = Math.max(0.0, Math.min(2.0, Number(scaleVal)));
        if (!isNaN(clamped)) {
            motionScale = clamped;
        }
    }

    function setMotionLevel(level) {
        if (level === "off") {
            motionScale = 0.0;
        } else if (level === "reduced") {
            motionScale = 0.6;
        } else if (level === "spring") {
            motionScale = 1.0;
        }
    }

    readonly property int animFast: Math.round(100 * motionScale)
    readonly property int animPopoverIn: Math.round(170 * motionScale)
    readonly property int animPopoverOut: Math.round(110 * motionScale)
    readonly property int animTheme: Math.round(160 * motionScale)
    readonly property int animOpacityIn: Math.round(120 * motionScale)
    readonly property int animOsd: Math.round(140 * motionScale)
    readonly property int animDrawerIn: Math.round(260 * motionScale)
    readonly property int animDrawerOut: Math.round(140 * motionScale)
    readonly property int animViewPush: Math.round(200 * motionScale)
    readonly property int animViewPop: Math.round(170 * motionScale)
    readonly property int animTabSwitch: Math.round(150 * motionScale)
    readonly property int animInlineSwap: Math.round(145 * motionScale)
    readonly property int animPillSlide: Math.round(175 * motionScale)
    readonly property int animPress: Math.round(85 * motionScale)
    readonly property int animThumb: Math.round(120 * motionScale)
    readonly property real pressScaleButton: motionEnabled ? 0.975 : 1.0
    readonly property real pressScaleCard: motionEnabled ? 0.988 : 1.0
    readonly property int animPushDistance: motionEnabled ? 24 : 0
    readonly property int animDepthRetreat: motionEnabled ? 14 : 0
    readonly property int animTabSlide: motionEnabled ? 10 : 0
    readonly property int animSpringEasing: motionEnabled ? Easing.OutBack : Easing.OutCubic
    readonly property real animSpringOvershoot: motionEnabled ? 0.65 : 0.0
    readonly property real animDrawerOvershoot: motionEnabled ? 0.9 : 0.0
    readonly property real animBlurOpacityFloor: 0.42

    // Formal typography scale (reactive via SettingsService, integer-rounded for crisp 1:1 QHD)
    property string fontFamily: "IBM Plex Sans"
    property string monoFontFamily: "JetBrains Mono"
    property real fontScale: 1.0 // Derived from uiFontSize / 12.0 for legacy consumers
    property int uiFontSize: 12       // 9..18 px (body; micro/caption derived proportionally)
    property int titleFontSize: 13    // 10..20 px (titles, TopBar, headers)
    property int monoFontSize: 12     // 9..18 px (monospace text, shortcuts, GTK/Qt fixed)
    property int displayFontSize: 36  // 28..52 px (hero clock & display numbers)
    property string fontRendering: "native" // "native" | "qt"
    readonly property int fontRenderType: fontRendering === "qt" ? Text.QtRendering : Text.NativeRendering

    function setTypography(uiFont, monoFont, scale, rendering, uiSize, titleSize, monoSize, displaySize) {
        if (uiFont && uiFont.length > 0) {
            fontFamily = uiFont;
        }
        if (monoFont && monoFont.length > 0) {
            monoFontFamily = monoFont;
        }
        if (typeof uiSize === "number" && uiSize >= 9 && uiSize <= 18) {
            uiFontSize = Math.round(uiSize);
            fontScale = uiFontSize / 12.0;
        } else if (typeof scale === "number" && scale >= 0.75 && scale <= 1.5) {
            fontScale = scale;
            uiFontSize = Math.max(9, Math.min(18, Math.round(12 * scale)));
        }
        if (typeof titleSize === "number" && titleSize >= 10 && titleSize <= 20) {
            titleFontSize = Math.round(titleSize);
        }
        if (typeof monoSize === "number" && monoSize >= 9 && monoSize <= 18) {
            monoFontSize = Math.round(monoSize);
        }
        if (typeof displaySize === "number" && displaySize >= 28 && displaySize <= 52) {
            displayFontSize = Math.round(displaySize);
        }
        if (rendering === "native" || rendering === "qt") {
            fontRendering = rendering;
        }
    }

    readonly property real fontSizeMicro: Math.max(8, Math.round(uiFontSize - 1.5))
    readonly property real fontSizeCaption: Math.max(9, Math.round(uiFontSize - 0.5))
    readonly property real fontSizeBody: uiFontSize
    readonly property real fontSizeTitle: titleFontSize
    readonly property real fontSizeDisplay: displayFontSize

    // Integer pixel sizes for TextInput / legacy bindings
    readonly property int fontSizeXs: Math.max(9, uiFontSize - 1)
    readonly property int fontSizeSm: uiFontSize
    readonly property int fontSizeMd: titleFontSize
}
