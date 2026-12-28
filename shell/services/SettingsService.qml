pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "../i18n"

QtObject {
    id: root

    readonly property string configDir: (Quickshell.env("HOME") || "") + "/.config/kj-shell"
    readonly property string settingsPath: configDir + "/settings.json"
    readonly property string helperPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-settings-helper";
    }
    readonly property string themeSyncPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-theme-sync";
    }
    readonly property string configToolPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-config-tool";
    }
    readonly property string umbrielConfigPath: (Quickshell.env("HOME") || "") + "/.config/umbriel/config.toml"
    readonly property string filesToolPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-files-tool";
    }

    // Wallpaper: absolute path of the user's image ("" = bundled light/dark default)
    property string wallpaperPath: ""
    property var wallpaperCandidates: [] // [{ name, path }] images in the XDG Pictures folder, newest first
    readonly property int wallpaperCandidateLimit: 23
    // XDG Pictures folder from ~/.config/user-dirs.dirs (falls back to ~/Pictures)
    property string picturesDir: (Quickshell.env("HOME") || "") + "/Pictures"

    // Phase 1 persisted settings (defaults preserve existing kj-shell behavior)
    property string motionLevel: "spring" // legacy derived field
    property real animationSpeed: 1.0     // 1.6 (Slow) .. 1.0 (Normal) .. 0.6 (Fast) .. 0.0 (Instant)
    property string gtkTheme: "Adwaita"
    property string cursorPack: "Adwaita"
    property int cursorSize: 24
    property string weatherCity: Strings.weatherDefaultCity
    property real weatherLat: 0.0
    property real weatherLon: 0.0
    property string weatherUnit: "C" // "C" | "F"
    property int weatherRefreshMin: 30 // 15 | 30 | 60
    property bool clock24h: true
    property bool showActiveWindow: true
    property bool showBarMetrics: true
    property int trayVisibleLimit: 3 // 3 | 4 | 5
    property int toastDurationSec: 5 // 3 | 5 | 8

    // Phase 2 persisted settings (Typography & Qt5/Qt6 theming)
    property string uiFont: "IBM Plex Sans"
    property string monoFont: "JetBrains Mono"
    property real fontScale: 1.0
    property int uiFontSize: 12
    property int titleFontSize: 13
    property int monoFontSize: 12
    property int displayFontSize: 36
    property string fontRendering: "native" // "native" | "qt"
    property bool qtSyncEnabled: true
    property string qtStyle: "Fusion" // "Fusion" | "Breeze"

    // Persisted system sound preferences
    property bool systemSoundsEnabled: true
    property real soundVolume: 0.60
    property bool soundCapture: true
    property bool soundNotifications: true

    // Persisted power / idle management & auto-theme schedule
    property int powerScreenOffMin: 0         // 0 = Never | 2 | 5 | 10 | 15 | 30
    property int powerLockMin: 0              // 0 = Never | 2 | 5 | 10 | 15 | 30
    property int powerSuspendMin: 0           // 0 = Never | 10 | 15 | 30 | 60
    property bool powerLockBeforeSuspend: true
    property bool powerRespectInhibitors: true
    property bool autoThemeEnabled: false
    property int autoThemeLightHour: 7        // 0..23
    property int autoThemeDarkHour: 20        // 0..23

    // Reactive save status for sidebar footer: "saved" | "saving" | "applied"
    property string saveState: "saved"
    property bool _loaded: false
    property bool _themesLoaded: false
    property bool _fontsLoaded: false
    property bool _qtChecked: false
    property bool fontsLoading: false

    // Installed GTK & cursor themes (populated on demand when AppearanceTab opens)
    property var installedGtkThemes: ["Adwaita"]
    property var installedCursorThemes: ["Adwaita"]

    // On-demand font discovery via fc-list (populated only when TypographyTab opens)
    property var availableUiFonts: ["IBM Plex Sans"]
    property var availableMonoFonts: ["JetBrains Mono"]
    property var recommendedUiFonts: ["IBM Plex Sans"]
    property var recommendedMonoFonts: ["JetBrains Mono"]

    // On-demand Qt environment detection (populated only when AppearanceTab opens)
    property bool qt6ctInstalled: false
    property bool qt5ctInstalled: false
    property var availableQtStyles: ["Fusion"]
    property bool qtPlatformThemeConfigured: false

    // Phase 3 Umbriel input config (loaded on demand when InputTab opens, 0 startup cost)
    property bool hasTouchpad: false
    property bool inputLoading: false
    property string inputValidationError: ""
    property string keyboardLayout: ""
    property var kbLayouts: ["us"]
    property string kbVariant: ""
    property string kbToggleOption: ""
    property int kbRepeatDelay: 600
    property int kbRepeatRate: 25
    property real mouseSensitivity: 0.0
    property string mouseAccelProfile: "adaptive"
    property bool mouseNaturalScroll: false
    property bool mouseLeftHanded: false
    property bool touchpadEnabled: true
    property bool touchpadTap: true
    property bool touchpadNaturalScroll: false
    property bool touchpadDisableWhileTyping: true

    // Phase 4 Umbriel display config + 15s singleton safety revert guard (0 idle CPU)
    property var displayOutputs: []
    property string selectedOutputName: ""
    property string displayValidationError: ""
    property bool displayRevertPending: false
    property int displayRevertSeconds: 0

    // Phase 4 Umbriel keybinds & autostart (loaded on demand when ShortcutsTab opens)
    property var keybindsList: []
    property var autostartList: []
    property string shortcutsValidationError: ""
    property bool recordingKeybind: false

    // On-demand hardware telemetry (populated once when SystemTab opens; cached in RAM)
    property string distroId: "arch"
    property string distroPretty: "Arch Linux"
    property string archName: "x86_64"
    property string kernelVersion: ""
    property string cpuModel: ""
    property string cpuDetail: ""
    property string gpuModel: ""
    property string gpuDetail: ""
    property string ramTotal: ""
    property string ramDetail: ""
    property string boardModel: ""
    property string boardDetail: ""
    property string storageModel: ""
    property string storageDetail: ""
    property int storagePercent: 0
    property var storageVolumes: []
    property string umbrielVersion: "Umbriel"
    property string quickshellVersion: "Quickshell"
    property string hostUser: ""
    property bool configValid: true
    property string displaySummary: ""
    property string displayDetail: ""
    property bool summaryCopied: false
    property bool _sysInfoLoaded: false

    // Ephemeral save/action feedback pill in SettingsWindow sidebar (hidden at rest, 250ms anti-flash guard)
    property string feedbackText: ""
    property string feedbackKind: "" // "" | "loading" | "success" | "error"
    property bool feedbackVisible: false
    property string _pendingLoadingText: ""
    // Global search deep-link target id (consumed and cleared by target tab)
    property string pendingHighlightId: ""

    property Timer feedbackDelayTimer: Timer {
        interval: 250
        repeat: false
        onTriggered: {
            if (root._pendingLoadingText.length > 0) {
                root.feedbackHideTimer.stop();
                root.feedbackText = root._pendingLoadingText;
                root.feedbackKind = "loading";
                root.feedbackVisible = true;
            }
        }
    }

    property Timer feedbackHideTimer: Timer {
        interval: 2600
        repeat: false
        onTriggered: root.feedbackVisible = false
    }

    function beginFeedbackLoading(text) {
        _pendingLoadingText = text || Strings.settingsApplying;
        if (feedbackVisible && feedbackKind === "loading") {
            feedbackText = _pendingLoadingText;
            return;
        }
        feedbackDelayTimer.restart();
    }

    function showFeedbackSuccess(text) {
        feedbackDelayTimer.stop();
        _pendingLoadingText = "";
        feedbackText = text || Strings.settingsSaved;
        feedbackKind = "success";
        feedbackVisible = true;
        feedbackHideTimer.interval = 2600;
        feedbackHideTimer.restart();
    }

    function showFeedbackError(text) {
        feedbackDelayTimer.stop();
        _pendingLoadingText = "";
        feedbackText = text || Strings.settingsInputValidationFallback;
        feedbackKind = "error";
        feedbackVisible = true;
        feedbackHideTimer.interval = 4000;
        feedbackHideTimer.restart();
    }

    onSaveStateChanged: {
        if (!_loaded) {
            return;
        }
        if (saveState === "validating") {
            beginFeedbackLoading(Strings.settingsApplying);
        } else if (saveState === "applied") {
            showFeedbackSuccess(Strings.settingsSaved);
        } else if (saveState === "saved") {
            feedbackDelayTimer.stop();
            _pendingLoadingText = "";
            if (feedbackKind === "loading") {
                feedbackVisible = false;
            }
        }
    }

    readonly property string distroIconName: {
        if (distroId === "arch" || distroId === "endeavouros" || distroId === "cachyos") {
            return "distro-arch";
        }
        if (distroId === "ubuntu" || distroId === "kubuntu" || distroId === "xubuntu" || distroId === "pop" || distroId === "linuxmint") {
            return "distro-ubuntu";
        }
        if (distroId === "debian") {
            return "distro-debian";
        }
        return "info";
    }
    readonly property color distroColor: {
        if (distroId === "arch" || distroId === "endeavouros" || distroId === "cachyos") {
            return "#1793D1";
        }
        if (distroId === "fedora") {
            return "#3C6EB4";
        }
        if (distroId === "ubuntu") {
            return "#E95420";
        }
        if (distroId === "debian") {
            return "#A80030";
        }
        if (distroId === "nixos") {
            return "#5277C3";
        }
        return Theme.textPrimary;
    }

    function applyMotionToTheme() {
        Theme.setAnimationSpeed(root.animationSpeed);
    }

    function applyTypographyToTheme() {
        Theme.setTypography(
            root.uiFont,
            root.monoFont,
            root.fontScale,
            root.fontRendering,
            root.uiFontSize,
            root.titleFontSize,
            root.monoFontSize,
            root.displayFontSize
        );
    }

    property Process desktopThemeSyncProc: Process {}
    property Process instantSchemeProc: Process {}

    function setThemeMode(mode, fromSchedule) {
        if (mode !== "light" && mode !== "dark") {
            return;
        }
        if (!fromSchedule && root.autoThemeEnabled) {
            root.autoThemeEnabled = false;
            NotificationService.notify(
                Strings.settingsTabAppearance,
                Strings.settingsAutoThemeDisabledTitle,
                Strings.settingsAutoThemeDisabledBody,
                { level: "warning" }
            );
            scheduleSave();
        }
        if (mode === Theme.mode) {
            return;
        }
        Theme.setMode(mode);
        // Fire native gsettings color-scheme immediately on frame 0 so XDG portal / Firefox react without Python startup delay
        instantSchemeProc.running = false;
        instantSchemeProc.command = [
            "gsettings", "set", "org.gnome.desktop.interface", "color-scheme",
            mode === "dark" ? "prefer-dark" : "prefer-light"
        ];
        instantSchemeProc.running = true;

        desktopThemeSyncProc.running = false;
        desktopThemeSyncProc.command = [
            themeSyncPath, "sync-desktop",
            "--mode", mode,
            "--gtk-theme", gtkTheme,
            "--cursor-theme", cursorPack,
            "--cursor-size", String(cursorSize),
            "--qt-sync", qtSyncEnabled ? "1" : "0",
            "--style", qtStyle,
            "--ui-font", uiFont,
            "--mono-font", monoFont,
            "--font-scale", String(fontScale),
            "--ui-font-pt", String(Math.max(8, Math.round(uiFontSize * 0.83))),
            "--mono-font-pt", String(Math.max(8, Math.round(monoFontSize * 0.83)))
        ];
        desktopThemeSyncProc.running = true;
        scheduleSave();
    }

    function setAnimationSpeed(scaleVal) {
        const clamped = Math.max(0.0, Math.min(2.0, Math.round(Number(scaleVal) * 100) / 100));
        if (isNaN(clamped) || clamped === animationSpeed) {
            return;
        }
        animationSpeed = clamped;
        motionLevel = clamped <= 0.01 ? "off" : (clamped <= 0.65 ? "reduced" : "spring");
        applyMotionToTheme();
        scheduleSave();
    }

    function setMotionLevel(level) {
        if (level === "off") {
            setAnimationSpeed(0.0);
        } else if (level === "reduced") {
            setAnimationSpeed(0.6);
        } else if (level === "spring") {
            setAnimationSpeed(1.0);
        }
    }

    function setGtkTheme(themeName) {
        const clean = (themeName || "").trim();
        if (clean.length === 0 || clean === gtkTheme) {
            return;
        }
        gtkTheme = clean;
        syncGtk(Theme.isDark);
        scheduleSave();
    }

    function setCursor(pack, size) {
        const cleanPack = (pack || "").trim();
        const validSize = (size === 32) ? 32 : 24;
        if (cleanPack.length > 0) {
            cursorPack = cleanPack;
        }
        cursorSize = validSize;
        syncGtk(Theme.isDark);
        syncUmbrielCursor();
        scheduleSave();
    }

    function setWeatherLocation(cityName, lat, lon) {
        const cleanCity = (cityName || "").trim();
        if (cleanCity.length === 0 || isNaN(lat) || isNaN(lon)) {
            return;
        }
        weatherCity = cleanCity;
        weatherLat = lat;
        weatherLon = lon;
        WeatherService.setLocation(cleanCity, lat, lon);
        scheduleSave();
    }

    function setWeatherUnit(unit) {
        if (unit !== "C" && unit !== "F") {
            return;
        }
        weatherUnit = unit;
        WeatherService.unit = unit;
        scheduleSave();
    }

    function setWeatherRefreshMin(mins) {
        const clamped = (mins === 15 || mins === 60) ? mins : 30;
        weatherRefreshMin = clamped;
        WeatherService.refreshMinutes = clamped;
        scheduleSave();
    }

    function setClock24h(enabled) {
        clock24h = Boolean(enabled);
        scheduleSave();
    }

    function setShowActiveWindow(enabled) {
        showActiveWindow = Boolean(enabled);
        scheduleSave();
    }

    function setShowBarMetrics(enabled) {
        showBarMetrics = Boolean(enabled);
        scheduleSave();
    }

    function setTrayVisibleLimit(limit) {
        trayVisibleLimit = (limit === 4 || limit === 5) ? limit : 3;
        scheduleSave();
    }

    function setToastDurationSec(sec) {
        toastDurationSec = (sec === 3 || sec === 8) ? sec : 5;
        NotificationService.defaultTimeoutMs = toastDurationSec * 1000;
        scheduleSave();
    }

    function setSystemSoundsEnabled(enabled) {
        systemSoundsEnabled = Boolean(enabled);
        SoundService.enabled = systemSoundsEnabled;
        scheduleSave();
    }

    function setSoundVolume(vol) {
        const clamped = Math.max(0.1, Math.min(1.0, Math.round(Number(vol) * 100) / 100));
        soundVolume = clamped;
        SoundService.volume = clamped;
        scheduleSave();
    }

    function setSoundCapture(enabled) {
        soundCapture = Boolean(enabled);
        SoundService.captureSounds = soundCapture;
        scheduleSave();
    }

    function setSoundNotifications(enabled) {
        soundNotifications = Boolean(enabled);
        SoundService.notificationSounds = soundNotifications;
        scheduleSave();
    }

    function setUiFont(family) {
        const clean = (family || "").trim();
        if (clean.length === 0 || clean === uiFont) {
            return;
        }
        uiFont = clean;
        applyTypographyToTheme();
        syncFonts();
        scheduleSave();
    }

    function setMonoFont(family) {
        const clean = (family || "").trim();
        if (clean.length === 0 || clean === monoFont) {
            return;
        }
        monoFont = clean;
        applyTypographyToTheme();
        syncFonts();
        scheduleSave();
    }

    function setFontScale(scale) {
        const clamped = Math.max(0.75, Math.min(1.5, Number(scale) || 1.0));
        setUiFontSize(Math.round(12 * clamped));
    }

    function setUiFontSize(px) {
        const clamped = Math.max(9, Math.min(18, Math.round(Number(px) || 12)));
        if (clamped === uiFontSize) {
            return;
        }
        uiFontSize = clamped;
        fontScale = Math.round((clamped / 12.0) * 100) / 100;
        applyTypographyToTheme();
        syncFonts();
        scheduleSave();
    }

    function setTitleFontSize(px) {
        const clamped = Math.max(10, Math.min(20, Math.round(Number(px) || 13)));
        if (clamped === titleFontSize) {
            return;
        }
        titleFontSize = clamped;
        applyTypographyToTheme();
        scheduleSave();
    }

    function setMonoFontSize(px) {
        const clamped = Math.max(9, Math.min(18, Math.round(Number(px) || 12)));
        if (clamped === monoFontSize) {
            return;
        }
        monoFontSize = clamped;
        applyTypographyToTheme();
        syncFonts();
        scheduleSave();
    }

    function setDisplayFontSize(px) {
        const clamped = Math.max(28, Math.min(52, Math.round(Number(px) || 36)));
        if (clamped === displayFontSize) {
            return;
        }
        displayFontSize = clamped;
        applyTypographyToTheme();
        scheduleSave();
    }

    function setFontRendering(mode) {
        const valid = (mode === "qt") ? "qt" : "native";
        if (valid === fontRendering) {
            return;
        }
        fontRendering = valid;
        applyTypographyToTheme();
        scheduleSave();
    }

    function setQtSyncEnabled(enabled) {
        qtSyncEnabled = Boolean(enabled);
        if (qtSyncEnabled) {
            syncQt(Theme.isDark);
        }
        scheduleSave();
    }

    function setQtStyle(style) {
        const clean = (style === "Breeze") ? "Breeze" : "Fusion";
        if (clean === qtStyle) {
            return;
        }
        qtStyle = clean;
        syncQt(Theme.isDark);
        scheduleSave();
    }

    function setPowerScreenOffMin(mins) {
        const v = Math.max(0, Math.min(120, Math.round(Number(mins) || 0)));
        if (v === powerScreenOffMin) return;
        powerScreenOffMin = v;
        scheduleSave();
    }

    function setPowerLockMin(mins) {
        const v = Math.max(0, Math.min(120, Math.round(Number(mins) || 0)));
        if (v === powerLockMin) return;
        powerLockMin = v;
        scheduleSave();
    }

    function setPowerSuspendMin(mins) {
        const v = Math.max(0, Math.min(240, Math.round(Number(mins) || 0)));
        if (v === powerSuspendMin) return;
        powerSuspendMin = v;
        scheduleSave();
    }

    function setPowerLockBeforeSuspend(enabled) {
        powerLockBeforeSuspend = Boolean(enabled);
        scheduleSave();
    }

    function setPowerRespectInhibitors(enabled) {
        powerRespectInhibitors = Boolean(enabled);
        scheduleSave();
    }

    function setAutoThemeEnabled(enabled) {
        autoThemeEnabled = Boolean(enabled);
        scheduleSave();
    }

    function setAutoThemeLightHour(hour) {
        const h = ((Math.round(Number(hour)) % 24) + 24) % 24;
        if (h === autoThemeLightHour) return;
        autoThemeLightHour = h;
        scheduleSave();
    }

    function setAutoThemeDarkHour(hour) {
        const h = ((Math.round(Number(hour)) % 24) + 24) % 24;
        if (h === autoThemeDarkHour) return;
        autoThemeDarkHour = h;
        scheduleSave();
    }

    function resetTypography() {
        uiFont = "IBM Plex Sans";
        monoFont = "JetBrains Mono";
        fontScale = 1.0;
        uiFontSize = 12;
        titleFontSize = 13;
        monoFontSize = 12;
        displayFontSize = 36;
        fontRendering = "native";
        applyTypographyToTheme();
        syncFonts();
        scheduleSave();
    }

    // ========================================================================
    // ATOMIC PERSISTENCE (~/.config/kj-shell/settings.json, 250ms debounce)
    // ========================================================================
    function serializePayload() {
        return JSON.stringify({
            theme: Theme.mode,
            motionLevel: root.motionLevel,
            animationSpeed: root.animationSpeed,
            gtkTheme: root.gtkTheme,
            cursorPack: root.cursorPack,
            cursorSize: root.cursorSize,
            weatherCity: root.weatherCity,
            weatherLat: root.weatherLat,
            weatherLon: root.weatherLon,
            weatherUnit: root.weatherUnit,
            weatherRefreshMin: root.weatherRefreshMin,
            clock24h: root.clock24h,
            showActiveWindow: root.showActiveWindow,
            showBarMetrics: root.showBarMetrics,
            trayVisibleLimit: root.trayVisibleLimit,
            toastDurationSec: root.toastDurationSec,
            uiFont: root.uiFont,
            monoFont: root.monoFont,
            fontScale: root.fontScale,
            uiFontSize: root.uiFontSize,
            titleFontSize: root.titleFontSize,
            monoFontSize: root.monoFontSize,
            displayFontSize: root.displayFontSize,
            fontRendering: root.fontRendering,
            qtSyncEnabled: root.qtSyncEnabled,
            qtStyle: root.qtStyle,
            systemSoundsEnabled: root.systemSoundsEnabled,
            soundVolume: root.soundVolume,
            soundCapture: root.soundCapture,
            soundNotifications: root.soundNotifications,
            powerScreenOffMin: root.powerScreenOffMin,
            powerLockMin: root.powerLockMin,
            powerSuspendMin: root.powerSuspendMin,
            powerLockBeforeSuspend: root.powerLockBeforeSuspend,
            powerRespectInhibitors: root.powerRespectInhibitors,
            autoThemeEnabled: root.autoThemeEnabled,
            autoThemeLightHour: root.autoThemeLightHour,
            autoThemeDarkHour: root.autoThemeDarkHour,
            wallpaperPath: root.wallpaperPath
        }, null, 2) + "\n";
    }

    // ========================================================================
    // WALLPAPER
    // ========================================================================
    function _isWallpaperPathValid(path) {
        if (path === "") {
            return true;
        }
        return path.startsWith("/") && path.indexOf("\n") < 0 && /\.(png|jpe?g|webp|bmp)$/i.test(path);
    }

    function setWallpaper(path) {
        const p = String(path || "");
        if (!root._isWallpaperPathValid(p)) {
            return;
        }
        wallpaperPath = p;
        Theme.setCustomWallpaper(p);
        scheduleSave();
    }

    property FileView userDirsFile: FileView {
        path: (Quickshell.env("HOME") || "") + "/.config/user-dirs.dirs"
        preload: true
        printErrors: false
        onLoaded: {
            const m = /^XDG_PICTURES_DIR="([^"\n]+)"/m.exec(text() || "");
            if (m) {
                const home = Quickshell.env("HOME") || "";
                const dir = m[1].replace(/^\$HOME/, home);
                if (dir.startsWith("/") && dir !== home) {
                    root.picturesDir = dir;
                }
            }
        }
    }

    property Process wallpaperScanProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text || "{}");
                    const items = (d && d.ok && Array.isArray(d.items)) ? d.items : [];
                    const out = [];
                    for (let i = 0; i < items.length && out.length < root.wallpaperCandidateLimit; ++i) {
                        const it = items[i];
                        if (it && !it.isDir && it.isImage && root._isWallpaperPathValid(String(it.path || ""))) {
                            out.push({ name: String(it.name || ""), path: String(it.path) });
                        }
                    }
                    root.wallpaperCandidates = out;
                } catch (err) {
                    root.wallpaperCandidates = [];
                }
            }
        }
    }

    // One-shot scan, run when the Appearance tab opens (no watcher, no polling)
    function refreshWallpapers() {
        if (wallpaperScanProc.running) {
            return;
        }
        wallpaperScanProc.command = [root.filesToolPath, "list", "--sort", "mtime", "--desc", "--", root.picturesDir];
        wallpaperScanProc.running = true;
    }

    function scheduleSave() {
        if (!root._loaded) {
            return;
        }
        root.saveState = "saving";
        appliedResetTimer.stop();
        saveDebounceTimer.restart();
    }

    property Timer saveDebounceTimer: Timer {
        interval: 250
        repeat: false
        onTriggered: {
            if (Quickshell.env("HOME")) {
                ensureDirProcess.running = true;
            }
        }
    }

    property Timer appliedResetTimer: Timer {
        interval: 1600
        repeat: false
        onTriggered: root.saveState = "saved"
    }

    property Process ensureDirProcess: Process {
        command: ["mkdir", "-p", root.configDir]
        onExited: function(exitCode) {
            if (exitCode === 0) {
                root.settingsFile.setText(root.serializePayload());
                root.saveState = "applied";
                root.appliedResetTimer.restart();
            }
        }
    }

    property FileView settingsFile: FileView {
        path: root.settingsPath
        preload: true
        blockWrites: true
        atomicWrites: true
        printErrors: false

        onLoaded: {
            root._applyJson(text() || "");
            root._loaded = true;
        }
        onLoadFailed: {
            root._loaded = true;
        }
    }

    function _applyJson(raw) {
        if (!raw || raw.trim().length === 0) {
            return;
        }
        try {
            const d = JSON.parse(raw);
            if (!d || typeof d !== "object") {
                return;
            }
            if (d.theme === "light" || d.theme === "dark") {
                Theme.setMode(d.theme);
            }
            if (typeof d.wallpaperPath === "string" && root._isWallpaperPathValid(d.wallpaperPath)) {
                wallpaperPath = d.wallpaperPath;
                Theme.setCustomWallpaper(wallpaperPath);
            }
            if (typeof d.animationSpeed === "number" && d.animationSpeed >= 0.0 && d.animationSpeed <= 2.0) {
                animationSpeed = Math.round(d.animationSpeed * 100) / 100;
                motionLevel = animationSpeed <= 0.01 ? "off" : (animationSpeed <= 0.65 ? "reduced" : "spring");
                applyMotionToTheme();
            } else if (d.motionLevel === "spring" || d.motionLevel === "reduced" || d.motionLevel === "off") {
                motionLevel = d.motionLevel;
                animationSpeed = d.motionLevel === "off" ? 0.0 : (d.motionLevel === "reduced" ? 0.6 : 1.0);
                applyMotionToTheme();
            }
            if (typeof d.gtkTheme === "string" && d.gtkTheme.trim().length > 0) {
                gtkTheme = d.gtkTheme.trim();
            }
            if (typeof d.cursorPack === "string" && d.cursorPack.trim().length > 0) {
                cursorPack = d.cursorPack.trim();
            }
            if (d.cursorSize === 24 || d.cursorSize === 32) {
                cursorSize = d.cursorSize;
            }
            syncUmbrielCursor();
            if (typeof d.weatherCity === "string" && d.weatherCity.trim().length > 0
                && typeof d.weatherLat === "number" && typeof d.weatherLon === "number") {
                weatherCity = d.weatherCity.trim();
                weatherLat = d.weatherLat;
                weatherLon = d.weatherLon;
                WeatherService.setLocation(weatherCity, weatherLat, weatherLon);
            }
            if (d.weatherUnit === "C" || d.weatherUnit === "F") {
                weatherUnit = d.weatherUnit;
                WeatherService.unit = weatherUnit;
            }
            if (d.weatherRefreshMin === 15 || d.weatherRefreshMin === 30 || d.weatherRefreshMin === 60) {
                weatherRefreshMin = d.weatherRefreshMin;
                WeatherService.refreshMinutes = weatherRefreshMin;
            }
            if (typeof d.clock24h === "boolean") {
                clock24h = d.clock24h;
            }
            if (typeof d.showActiveWindow === "boolean") {
                showActiveWindow = d.showActiveWindow;
            }
            if (typeof d.showBarMetrics === "boolean") {
                showBarMetrics = d.showBarMetrics;
            }
            if (d.trayVisibleLimit === 3 || d.trayVisibleLimit === 4 || d.trayVisibleLimit === 5) {
                trayVisibleLimit = d.trayVisibleLimit;
            }
            if (d.toastDurationSec === 3 || d.toastDurationSec === 5 || d.toastDurationSec === 8) {
                toastDurationSec = d.toastDurationSec;
                NotificationService.defaultTimeoutMs = toastDurationSec * 1000;
            }
            if (typeof d.uiFont === "string" && d.uiFont.trim().length > 0) {
                uiFont = d.uiFont.trim();
            }
            if (typeof d.monoFont === "string" && d.monoFont.trim().length > 0) {
                monoFont = d.monoFont.trim();
            }
            if (typeof d.fontScale === "number" && d.fontScale >= 0.75 && d.fontScale <= 1.5) {
                fontScale = d.fontScale;
            }
            if (typeof d.uiFontSize === "number" && d.uiFontSize >= 9 && d.uiFontSize <= 18) {
                uiFontSize = Math.round(d.uiFontSize);
                fontScale = Math.round((uiFontSize / 12.0) * 100) / 100;
            } else if (typeof d.fontScale === "number" && d.fontScale !== 1.0) {
                uiFontSize = Math.max(9, Math.min(18, Math.round(12 * d.fontScale)));
            }
            if (typeof d.titleFontSize === "number" && d.titleFontSize >= 10 && d.titleFontSize <= 20) {
                titleFontSize = Math.round(d.titleFontSize);
            } else if (typeof d.fontScale === "number" && d.fontScale !== 1.0) {
                titleFontSize = Math.max(10, Math.min(20, Math.round(13 * d.fontScale)));
            }
            if (typeof d.monoFontSize === "number" && d.monoFontSize >= 9 && d.monoFontSize <= 18) {
                monoFontSize = Math.round(d.monoFontSize);
            } else if (typeof d.fontScale === "number" && d.fontScale !== 1.0) {
                monoFontSize = Math.max(9, Math.min(18, Math.round(12 * d.fontScale)));
            }
            if (typeof d.displayFontSize === "number" && d.displayFontSize >= 28 && d.displayFontSize <= 52) {
                displayFontSize = Math.round(d.displayFontSize);
            } else if (typeof d.fontScale === "number" && d.fontScale !== 1.0) {
                displayFontSize = Math.max(28, Math.min(52, Math.round(36 * d.fontScale)));
            }
            if (d.fontRendering === "native" || d.fontRendering === "qt") {
                fontRendering = d.fontRendering;
            }
            if (typeof d.systemSoundsEnabled === "boolean") {
                systemSoundsEnabled = d.systemSoundsEnabled;
                SoundService.enabled = systemSoundsEnabled;
            }
            if (typeof d.soundVolume === "number" && !isNaN(d.soundVolume)) {
                soundVolume = Math.max(0.1, Math.min(1.0, d.soundVolume));
                SoundService.volume = soundVolume;
            }
            if (typeof d.soundCapture === "boolean") {
                soundCapture = d.soundCapture;
                SoundService.captureSounds = soundCapture;
            }
            if (typeof d.soundNotifications === "boolean") {
                soundNotifications = d.soundNotifications;
                SoundService.notificationSounds = soundNotifications;
            }
            if (typeof d.qtSyncEnabled === "boolean") {
                qtSyncEnabled = d.qtSyncEnabled;
            }
            if (d.qtStyle === "Fusion" || d.qtStyle === "Breeze") {
                qtStyle = d.qtStyle;
            }
            if (typeof d.powerScreenOffMin === "number" && d.powerScreenOffMin >= 0 && d.powerScreenOffMin <= 120) {
                powerScreenOffMin = Math.round(d.powerScreenOffMin);
            }
            if (typeof d.powerLockMin === "number" && d.powerLockMin >= 0 && d.powerLockMin <= 120) {
                powerLockMin = Math.round(d.powerLockMin);
            }
            if (typeof d.powerSuspendMin === "number" && d.powerSuspendMin >= 0 && d.powerSuspendMin <= 240) {
                powerSuspendMin = Math.round(d.powerSuspendMin);
            }
            if (typeof d.powerLockBeforeSuspend === "boolean") {
                powerLockBeforeSuspend = d.powerLockBeforeSuspend;
            }
            if (typeof d.powerRespectInhibitors === "boolean") {
                powerRespectInhibitors = d.powerRespectInhibitors;
            }
            if (typeof d.autoThemeEnabled === "boolean") {
                autoThemeEnabled = d.autoThemeEnabled;
            }
            if (typeof d.autoThemeLightHour === "number" && d.autoThemeLightHour >= 0 && d.autoThemeLightHour <= 23) {
                autoThemeLightHour = Math.round(d.autoThemeLightHour);
            }
            if (typeof d.autoThemeDarkHour === "number" && d.autoThemeDarkHour >= 0 && d.autoThemeDarkHour <= 23) {
                autoThemeDarkHour = Math.round(d.autoThemeDarkHour);
            }
            applyTypographyToTheme();
        } catch (err) {
            // Keep safe defaults on malformed JSON
        }
    }

    // ========================================================================
    // GTK3 / GTK4 SYNCHRONIZATION (zero sh -c, direct Process argument arrays)
    // ========================================================================
    property Process gsettingsColorProc: Process {}
    property Process gsettingsThemeProc: Process {}
    property Process gsettingsCursorProc: Process {}
    property Process gsettingsCursorSizeProc: Process {}
    property Process gtkIniProc: Process {}
    property Process umbrielCursorThemeProc: Process {}
    property Process umbrielCursorSizeProc: Process {}
    property Process gsettingsFontProc: Process {}
    property Process gsettingsMonoFontProc: Process {}
    property Process gtkFontIniProc: Process {}
    property Process qtSyncProc: Process {}

    function syncFonts() {
        const uiPt = Math.max(8, Math.round(uiFontSize * 0.83));
        const monoPt = Math.max(8, Math.round(monoFontSize * 0.83));
        gsettingsFontProc.running = false;
        gsettingsFontProc.command = ["gsettings", "set", "org.gnome.desktop.interface", "font-name", uiFont + " " + uiPt];
        gsettingsFontProc.running = true;

        gsettingsMonoFontProc.running = false;
        gsettingsMonoFontProc.command = ["gsettings", "set", "org.gnome.desktop.interface", "monospace-font-name", monoFont + " " + monoPt];
        gsettingsMonoFontProc.running = true;

        gtkFontIniProc.running = false;
        gtkFontIniProc.command = [
            themeSyncPath, "sync-gtk-font",
            "--ui-font", uiFont,
            "--font-scale", String(fontScale),
            "--ui-font-pt", String(uiPt)
        ];
        gtkFontIniProc.running = true;

        syncQt(Theme.isDark);
    }

    function syncQt(isDarkMode) {
        if (!qtSyncEnabled || !qt6ctInstalled) {
            return;
        }
        const uiPt = Math.max(8, Math.round(uiFontSize * 0.83));
        const monoPt = Math.max(8, Math.round(monoFontSize * 0.83));
        qtSyncProc.running = false;
        qtSyncProc.command = [
            themeSyncPath, "sync-qt",
            "--mode", isDarkMode ? "dark" : "light",
            "--style", qtStyle,
            "--ui-font", uiFont,
            "--mono-font", monoFont,
            "--font-scale", String(fontScale),
            "--ui-font-pt", String(uiPt),
            "--mono-font-pt", String(monoPt)
        ];
        qtSyncProc.running = true;
    }

    function syncUmbrielCursor() {
        if (cursorPack.length > 0) {
            umbrielCursorThemeProc.running = false;
            umbrielCursorThemeProc.command = ["umbriel", "config", "set", "input.cursor.theme", cursorPack];
            umbrielCursorThemeProc.running = true;
        }
        umbrielCursorSizeProc.running = false;
        umbrielCursorSizeProc.command = ["umbriel", "config", "set", "input.cursor.size", String(cursorSize)];
        umbrielCursorSizeProc.running = true;
    }

    function syncGtk(isDarkMode) {
        const scheme = isDarkMode ? "prefer-dark" : "prefer-light";
        gsettingsColorProc.running = false;
        gsettingsColorProc.command = ["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", scheme];
        gsettingsColorProc.running = true;

        if (gtkTheme.length > 0) {
            gsettingsThemeProc.running = false;
            gsettingsThemeProc.command = ["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", gtkTheme];
            gsettingsThemeProc.running = true;
        }
        if (cursorPack.length > 0) {
            gsettingsCursorProc.running = false;
            gsettingsCursorProc.command = ["gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", cursorPack];
            gsettingsCursorProc.running = true;
        }
        gsettingsCursorSizeProc.running = false;
        gsettingsCursorSizeProc.command = ["gsettings", "set", "org.gnome.desktop.interface", "cursor-size", String(cursorSize)];
        gsettingsCursorSizeProc.running = true;

        gtkIniProc.running = false;
        gtkIniProc.command = [
            helperPath, "update-gtk-ini",
            gtkTheme, cursorPack, String(cursorSize), isDarkMode ? "1" : "0"
        ];
        gtkIniProc.running = true;
    }

    // ========================================================================
    // ON-DEMAND INSTALLED THEMES & SYSTEM TELEMETRY (0% idle CPU)
    // ========================================================================
    property Process themesProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text || "{}");
                    if (Array.isArray(data.gtkThemes) && data.gtkThemes.length > 0) {
                        root.installedGtkThemes = data.gtkThemes;
                    }
                    if (Array.isArray(data.cursorThemes) && data.cursorThemes.length > 0) {
                        root.installedCursorThemes = data.cursorThemes;
                    }
                    root._themesLoaded = true;
                } catch (err) {
                    // Keep fallback lists
                }
            }
        }
    }

    function refreshInstalledThemes() {
        refreshQtEnv();
        if (_themesLoaded || themesProc.running) {
            return;
        }
        themesProc.command = [helperPath, "list-themes"];
        themesProc.running = true;
    }

    // On-demand Qt environment check (never runs at shell startup)
    property Process qtDetectProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text || "{}");
                    root.qt6ctInstalled = Boolean(d.qt6ctInstalled);
                    root.qt5ctInstalled = Boolean(d.qt5ctInstalled);
                    if (Array.isArray(d.qtStyles) && d.qtStyles.length > 0) {
                        root.availableQtStyles = d.qtStyles;
                    }
                    root.qtPlatformThemeConfigured = Boolean(d.platformThemeConfigured);
                    root._qtChecked = true;
                } catch (err) {
                    // Keep safe defaults
                }
            }
        }
    }

    function refreshQtEnv() {
        if (_qtChecked || qtDetectProc.running) {
            return;
        }
        qtDetectProc.command = [themeSyncPath, "detect-qt", "--umbriel-config", umbrielConfigPath];
        qtDetectProc.running = true;
    }

    // On-demand asynchronous fc-list font discovery (strictly when TypographyTab opens)
    function _parseFontList(raw) {
        const seen = {};
        const out = [];
        const lines = (raw || "").split("\n");
        for (let i = 0; i < lines.length; ++i) {
            const name = lines[i].trim();
            if (name.length > 0 && !seen[name]) {
                seen[name] = true;
                out.push(name);
            }
        }
        out.sort(function(a, b) { return a.localeCompare(b, Strings.localeCode); });
        return out;
    }

    function _filterRecommended(installed, candidates) {
        const set = {};
        for (let i = 0; i < installed.length; ++i) {
            set[installed[i].toLowerCase()] = installed[i];
        }
        const out = [];
        for (let j = 0; j < candidates.length; ++j) {
            const key = candidates[j].toLowerCase();
            if (set[key]) {
                out.push(set[key]);
            }
        }
        return out.length > 0 ? out : installed.slice(0, 4);
    }

    property Process fcListUiProc: Process {
        command: ["fc-list", "--format=%{family[0]}\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = root._parseFontList(this.text || "");
                if (list.length > 0) {
                    root.availableUiFonts = list;
                    root.recommendedUiFonts = root._filterRecommended(
                        list,
                        ["IBM Plex Sans", "Inter", "Geist", "Plus Jakarta Sans", "Noto Sans"]
                    );
                }
            }
        }
        onExited: {
            if (!root.fcListMonoProc.running) {
                root.fontsLoading = false;
                root._fontsLoaded = true;
            }
        }
    }

    property Process fcListMonoProc: Process {
        command: ["fc-list", ":spacing=100", "--format=%{family[0]}\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = root._parseFontList(this.text || "");
                if (list.length > 0) {
                    root.availableMonoFonts = list;
                    root.recommendedMonoFonts = root._filterRecommended(
                        list,
                        ["JetBrains Mono", "IBM Plex Mono", "Fira Code", "Adwaita Mono"]
                    );
                }
            }
        }
        onExited: {
            if (!root.fcListUiProc.running) {
                root.fontsLoading = false;
                root._fontsLoaded = true;
            }
        }
    }

    function loadFontsIfNeeded() {
        if (_fontsLoaded || fontsLoading) {
            return;
        }
        fontsLoading = true;
        fcListUiProc.running = true;
        fcListMonoProc.running = true;
    }

    // ========================================================================
    // ON-DEMAND UMBRIEL INPUT CONFIG (Phase 3 — kj-config-tool, 0 idle CPU)
    // ========================================================================
    property Process inputReadProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text || "{}");
                    if (!d.ok) {
                        return;
                    }
                    root.hasTouchpad = Boolean(d.hasTouchpad);
                    if (d.liveLayout && d.liveLayout.length > 0) {
                        root.keyboardLayout = d.liveLayout;
                    }
                    if (d.keyboard) {
                        if (Array.isArray(d.keyboard.layouts) && d.keyboard.layouts.length > 0) {
                            root.kbLayouts = d.keyboard.layouts;
                        }
                        root.kbVariant = d.keyboard.variant || "";
                        root.kbToggleOption = d.keyboard.toggleOption || "";
                        root.kbRepeatDelay = Number(d.keyboard.repeatDelay || 600);
                        root.kbRepeatRate = Number(d.keyboard.repeatRate || 25);
                    }
                    if (d.mouse) {
                        root.mouseSensitivity = Number(d.mouse.sensitivity || 0.0);
                        root.mouseAccelProfile = d.mouse.accelProfile || "adaptive";
                        root.mouseNaturalScroll = Boolean(d.mouse.naturalScroll);
                        root.mouseLeftHanded = Boolean(d.mouse.leftHanded);
                    }
                    if (d.touchpad) {
                        root.touchpadEnabled = Boolean(d.touchpad.enabled);
                        root.touchpadTap = Boolean(d.touchpad.tap);
                        root.touchpadNaturalScroll = Boolean(d.touchpad.naturalScroll);
                        root.touchpadDisableWhileTyping = Boolean(d.touchpad.disableWhileTyping);
                    }
                } catch (err) {
                    // Ignore malformed output
                }
            }
        }
        onExited: root.inputLoading = false
    }

    property string _lastApplyStderr: ""

    property Process inputApplyProc: Process {
        stderr: StdioCollector {
            onStreamFinished: {
                root._lastApplyStderr = (this.text || "").trim();
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (this.text || "").trim();
                if (raw.length === 0) {
                    root.inputValidationError = root._lastApplyStderr || Strings.settingsInputValidationFallback;
                    root.saveState = "saved";
                    root.showFeedbackError(Strings.settingsInputValidationFallback);
                    root.loadInputConfig();
                    return;
                }
                try {
                    const d = JSON.parse(raw);
                    if (d.ok) {
                        root.inputValidationError = "";
                        root.saveState = "applied";
                        root.appliedResetTimer.restart();
                        root.loadInputConfig();
                        root.refreshSystemInfo();
                    } else {
                        root.inputValidationError = d.error || root._lastApplyStderr || Strings.settingsInputValidationFallback;
                        root.saveState = "saved";
                        root.showFeedbackError(Strings.settingsInputValidationFallback);
                        root.loadInputConfig();
                    }
                } catch (err) {
                    root.inputValidationError = root._lastApplyStderr || raw || Strings.settingsInputValidationFallback;
                    root.saveState = "saved";
                    root.showFeedbackError(Strings.settingsInputValidationFallback);
                    root.loadInputConfig();
                }
            }
        }
    }

    function loadInputConfig() {
        if (inputReadProc.running) {
            return;
        }
        inputLoading = true;
        inputReadProc.command = [configToolPath, "read-input", "--config", umbrielConfigPath];
        inputReadProc.running = true;
    }

    function applyInputPatch(patchObject) {
        if (!patchObject || typeof patchObject !== "object") {
            return;
        }
        appliedResetTimer.stop();
        _lastApplyStderr = "";
        saveState = "validating";
        if (inputApplyProc.running) {
            inputApplyProc.running = false;
        }
        inputApplyProc.command = [
            configToolPath, "apply-input",
            "--config", umbrielConfigPath,
            "--json", JSON.stringify(patchObject)
        ];
        inputApplyProc.running = true;
    }

    function clearInputError() {
        inputValidationError = "";
    }

    // ========================================================================
    // ON-DEMAND UMBRIEL DISPLAY CONFIG + 15s SINGLETON REVERT GUARD (Phase 4)
    // ========================================================================
    property Timer displayRevertTimer: Timer {
        interval: 1000
        repeat: true
        running: false
        onTriggered: {
            if (root.displayRevertSeconds > 1) {
                root.displayRevertSeconds -= 1;
            } else {
                root.revertDisplayConfig();
            }
        }
    }

    property Process displayReadProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text || "{}");
                    if (d.ok && Array.isArray(d.outputs)) {
                        root.displayOutputs = d.outputs;
                        if (d.outputs.length > 0) {
                            const stillExists = d.outputs.some(function(o) { return o.name === root.selectedOutputName; });
                            if (!stillExists) {
                                root.selectedOutputName = d.outputs[0].name;
                            }
                        }
                    }
                } catch (err) {
                    // Ignore malformed output
                }
            }
        }
    }

    property string _lastDisplayStderr: ""
    property bool _pendingDisplayConfirm: true
    property Process displayApplyProc: Process {
        stderr: StdioCollector {
            onStreamFinished: root._lastDisplayStderr = (this.text || "").trim()
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (this.text || "").trim();
                try {
                    const d = JSON.parse(raw || "{}");
                    if (d.ok) {
                        root.displayValidationError = "";
                        if (root._pendingDisplayConfirm) {
                            root.displayRevertSeconds = 15;
                            root.displayRevertPending = true;
                            root.displayRevertTimer.restart();
                            root.saveState = "applied";
                        } else {
                            root.saveState = "applied";
                            root.appliedResetTimer.restart();
                        }
                        root.loadDisplayConfig();
                    } else {
                        root.displayValidationError = d.error || root._lastDisplayStderr || Strings.settingsInputValidationFallback;
                        root.saveState = "saved";
                        root.showFeedbackError(Strings.settingsInputValidationFallback);
                        root.loadDisplayConfig();
                    }
                } catch (err) {
                    root.displayValidationError = root._lastDisplayStderr || raw || Strings.settingsInputValidationFallback;
                    root.saveState = "saved";
                    root.showFeedbackError(Strings.settingsInputValidationFallback);
                    root.loadDisplayConfig();
                }
            }
        }
    }

    property Process displayRestoreProc: Process {
        onExited: {
            root.loadDisplayConfig();
            root.refreshSystemInfo();
            root.saveState = "saved";
            NotificationService.notify(
                Strings.settingsTabDisplay,
                Strings.settingsTabDisplay,
                Strings.settingsDisplayRevertedToast
            );
        }
    }

    function loadDisplayConfig() {
        if (displayReadProc.running) {
            return;
        }
        displayReadProc.command = [configToolPath, "read-display", "--config", umbrielConfigPath];
        displayReadProc.running = true;
    }

    function applyDisplayChange(patchObject, requireConfirm) {
        if (!patchObject || typeof patchObject !== "object") {
            return;
        }
        appliedResetTimer.stop();
        _lastDisplayStderr = "";
        _pendingDisplayConfirm = (requireConfirm !== false);
        saveState = "validating";
        const cmd = [
            configToolPath, "apply-display",
            "--config", umbrielConfigPath,
            "--json", JSON.stringify(patchObject)
        ];
        if (displayRevertPending) {
            cmd.push("--keep-backup");
        }
        displayApplyProc.running = false;
        displayApplyProc.command = cmd;
        displayApplyProc.running = true;
    }

    function confirmDisplayConfig() {
        displayRevertTimer.stop();
        displayRevertPending = false;
        displayRevertSeconds = 0;
        saveState = "applied";
        appliedResetTimer.restart();
        refreshSystemInfo();
    }

    function revertDisplayConfig() {
        displayRevertTimer.stop();
        displayRevertPending = false;
        displayRevertSeconds = 0;
        saveState = "validating";
        displayRestoreProc.running = false;
        displayRestoreProc.command = [configToolPath, "restore-backup", "--config", umbrielConfigPath];
        displayRestoreProc.running = true;
    }

    function clearDisplayError() {
        displayValidationError = "";
    }

    // ========================================================================
    // ON-DEMAND UMBRIEL KEYBINDS & AUTOSTART (Phase 4 — kj-config-tool)
    // ========================================================================
    signal keybindSaved()
    signal keybindSaveFailed(string errorMsg)

    // Crash-safe global keybind inhibition session active strictly while recordingKeybind === true
    property Process keybindInhibitProc: Process {
        onExited: {
            if (root.recordingKeybind) {
                root.recordingKeybind = false;
            }
        }
    }

    onRecordingKeybindChanged: {
        if (recordingKeybind) {
            if (!keybindInhibitProc.running) {
                keybindInhibitProc.command = [
                    configToolPath, "inhibit-keybinds",
                    "--timeout", "20",
                    "--config", umbrielConfigPath
                ];
                keybindInhibitProc.running = true;
            }
        } else {
            if (keybindInhibitProc.running) {
                keybindInhibitProc.running = false;
            }
        }
    }

    function canonicalCombo(comboStr) {
        const raw = String(comboStr || "").trim();
        if (raw.length === 0) {
            return "";
        }
        const modOrder = ["Super", "Ctrl", "Alt", "Shift"];
        const modAliases = {
            "mod": "Super", "mod4": "Super", "super": "Super", "super_l": "Super", "super_r": "Super",
            "meta": "Super", "logo": "Super", "win": "Super",
            "ctrl": "Ctrl", "control": "Ctrl", "control_l": "Ctrl", "control_r": "Ctrl",
            "alt": "Alt", "mod1": "Alt", "alt_l": "Alt", "alt_r": "Alt",
            "shift": "Shift", "shift_l": "Shift", "shift_r": "Shift"
        };
        const keyAliases = {
            "enter": "Return", "return": "Return", "kp_enter": "Return",
            "esc": "Escape", "escape": "Escape",
            "space": "Space",
            "tab": "Tab", "backtab": "Tab", "iso_left_tab": "Tab",
            "backspace": "BackSpace", "back_space": "BackSpace",
            "del": "Delete", "delete": "Delete",
            "print": "Print", "printscreen": "Print", "sys_req": "Print",
            "caps_lock": "Caps_Lock", "capslock": "Caps_Lock",
            "left": "Left", "right": "Right", "up": "Up", "down": "Down",
            "home": "Home", "end": "End", "page_up": "Page_Up", "page_down": "Page_Down", "insert": "Insert",
            "minus": "Minus", "equal": "Equal", "comma": "Comma", "period": "Period",
            "slash": "Slash", "backslash": "Backslash",
            "bracketleft": "BracketLeft", "bracketright": "BracketRight",
            "semicolon": "Semicolon", "apostrophe": "Apostrophe", "grave": "Grave",
            "xf86audioraisevolume": "XF86AudioRaiseVolume",
            "xf86audiolowervolume": "XF86AudioLowerVolume",
            "xf86audiomute": "XF86AudioMute",
            "xf86audioplay": "XF86AudioPlay",
            "xf86audiopause": "XF86AudioPause",
            "xf86audionext": "XF86AudioNext",
            "xf86audioprev": "XF86AudioPrev",
            "xf86monbrightnessup": "XF86MonBrightnessUp",
            "xf86monbrightnessdown": "XF86MonBrightnessDown"
        };
        const mods = {};
        const keys = [];
        const parts = raw.split("+");
        for (let i = 0; i < parts.length; ++i) {
            const tok = parts[i].trim();
            if (tok.length === 0) continue;
            const low = tok.toLowerCase();
            if (modAliases[low]) {
                mods[modAliases[low]] = true;
            } else if (keyAliases[low]) {
                keys.push(keyAliases[low]);
            } else if (/^f([1-9]|1[0-9]|2[0-4])$/.test(low)) {
                keys.push(low.toUpperCase());
            } else if (tok.length === 1) {
                keys.push(tok.toUpperCase());
            } else {
                keys.push(tok);
            }
        }
        const ordered = [];
        for (let m = 0; m < modOrder.length; ++m) {
            if (mods[modOrder[m]]) ordered.push(modOrder[m]);
        }
        return ordered.concat(keys).join("+");
    }

    function findKeybindConflict(comboStr, ignoreCombo) {
        const target = canonicalCombo(comboStr);
        if (target.length === 0) {
            return "";
        }
        const ignored = canonicalCombo(ignoreCombo || "");
        const list = keybindsList || [];
        for (let i = 0; i < list.length; ++i) {
            const exCanon = canonicalCombo(list[i].combo || "");
            if (exCanon.length > 0 && exCanon === target && (ignored.length === 0 || exCanon !== ignored)) {
                return list[i].action || list[i].combo || "";
            }
        }
        const xkbMap = {
            "grp:alt_shift_toggle": "Alt+Shift",
            "grp:win_space_toggle": "Super+Space",
            "grp:caps_toggle": "Caps_Lock",
            "grp:ctrl_shift_toggle": "Ctrl+Shift",
            "grp:alt_space_toggle": "Alt+Space",
            "grp:ctrl_alt_toggle": "Ctrl+Alt"
        };
        const mappedXkb = xkbMap[kbToggleOption || ""] || "";
        if (mappedXkb.length > 0 && canonicalCombo(mappedXkb) === target) {
            return Strings.settingsKbXkbConflictPrefix + " (" + kbToggleOption + ")";
        }
        return "";
    }

    property Process shortcutsReadProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text || "{}");
                    if (d.ok) {
                        if (Array.isArray(d.keybinds)) root.keybindsList = d.keybinds;
                        if (Array.isArray(d.autostart)) root.autostartList = d.autostart;
                        if (typeof d.kbToggleOption === "string") root.kbToggleOption = d.kbToggleOption;
                    }
                } catch (err) {
                    // Ignore malformed output
                }
            }
        }
    }

    property string _lastShortcutsStderr: ""
    property Process shortcutsApplyProc: Process {
        stderr: StdioCollector {
            onStreamFinished: root._lastShortcutsStderr = (this.text || "").trim()
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (this.text || "").trim();
                try {
                    const d = JSON.parse(raw || "{}");
                    if (d.ok) {
                        root.shortcutsValidationError = "";
                        root.saveState = "applied";
                        root.appliedResetTimer.restart();
                        root.loadShortcutsConfig();
                        root.keybindSaved();
                    } else {
                        let msg = d.error || root._lastShortcutsStderr || Strings.settingsInputValidationFallback;
                        if (d.error === "conflict") {
                            msg = Strings.settingsKbConflictInlinePrefix + " " + (d.conflict_action || d.combo || "") + ". " + Strings.settingsKbConflictInlineSuffix;
                        }
                        root.shortcutsValidationError = msg;
                        root.saveState = "saved";
                        root.showFeedbackError(Strings.settingsInputValidationFallback);
                        root.loadShortcutsConfig();
                        root.keybindSaveFailed(msg);
                    }
                } catch (err) {
                    const msg = root._lastShortcutsStderr || raw || Strings.settingsInputValidationFallback;
                    root.shortcutsValidationError = msg;
                    root.saveState = "saved";
                    root.showFeedbackError(Strings.settingsInputValidationFallback);
                    root.loadShortcutsConfig();
                    root.keybindSaveFailed(msg);
                }
            }
        }
    }

    function loadShortcutsConfig() {
        if (shortcutsReadProc.running) {
            return;
        }
        shortcutsReadProc.command = [configToolPath, "read-shortcuts", "--config", umbrielConfigPath];
        shortcutsReadProc.running = true;
    }

    function upsertKeybind(oldCombo, newCombo, action, title) {
        recordingKeybind = false;
        appliedResetTimer.stop();
        _lastShortcutsStderr = "";
        saveState = "validating";
        shortcutsApplyProc.running = false;
        shortcutsApplyProc.command = [
            configToolPath, "apply-keybinds",
            "--config", umbrielConfigPath,
            "--json", JSON.stringify({
                op: "upsert",
                oldCombo: oldCombo || "",
                newCombo: newCombo || "",
                action: action || "",
                title: title || ""
            })
        ];
        shortcutsApplyProc.running = true;
    }

    function removeKeybind(combo) {
        appliedResetTimer.stop();
        _lastShortcutsStderr = "";
        saveState = "validating";
        shortcutsApplyProc.running = false;
        shortcutsApplyProc.command = [
            configToolPath, "apply-keybinds",
            "--config", umbrielConfigPath,
            "--json", JSON.stringify({ op: "delete", oldCombo: combo || "" })
        ];
        shortcutsApplyProc.running = true;
    }

    function updateAutostart(items) {
        appliedResetTimer.stop();
        _lastShortcutsStderr = "";
        saveState = "validating";
        shortcutsApplyProc.running = false;
        shortcutsApplyProc.command = [
            configToolPath, "apply-autostart",
            "--config", umbrielConfigPath,
            "--json", JSON.stringify({ items: items || [] })
        ];
        shortcutsApplyProc.running = true;
    }

    function clearShortcutsError() {
        shortcutsValidationError = "";
    }

    property Process sysInfoProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text || "{}");
                    if (d.distroId) root.distroId = d.distroId;
                    if (d.distroPretty) root.distroPretty = d.distroPretty;
                    if (d.arch) root.archName = d.arch;
                    if (d.kernel) root.kernelVersion = d.kernel;
                    if (d.cpu) root.cpuModel = d.cpu;
                    if (d.cpuDetail !== undefined) root.cpuDetail = d.cpuDetail;
                    if (d.gpu) root.gpuModel = d.gpu;
                    if (d.gpuDetail !== undefined) root.gpuDetail = d.gpuDetail;
                    if (d.ram) root.ramTotal = d.ram;
                    if (d.ramDetail !== undefined) root.ramDetail = d.ramDetail;
                    if (d.board) root.boardModel = d.board;
                    if (d.boardDetail !== undefined) root.boardDetail = d.boardDetail;
                    if (d.storage) root.storageModel = d.storage;
                    if (d.storageDetail !== undefined) root.storageDetail = d.storageDetail;
                    if (d.storagePercent !== undefined) root.storagePercent = Math.max(0, Math.min(100, Number(d.storagePercent) || 0));
                    if (Array.isArray(d.storageVolumes)) root.storageVolumes = d.storageVolumes;
                    if (d.umbrielVersion) root.umbrielVersion = d.umbrielVersion;
                    if (d.quickshellVersion) root.quickshellVersion = d.quickshellVersion;
                    if (d.hostUser !== undefined) root.hostUser = d.hostUser;
                    root.configValid = Boolean(d.configValid);
                    if (d.displaySummary) root.displaySummary = d.displaySummary;
                    if (d.displayDetail !== undefined) root.displayDetail = d.displayDetail;
                    root._sysInfoLoaded = true;
                } catch (err) {
                    // Ignore partial output
                }
            }
        }
    }

    function refreshSystemInfo(force) {
        if ((_sysInfoLoaded && !force) || sysInfoProc.running) {
            return;
        }
        sysInfoProc.command = [helperPath, "system-info", umbrielConfigPath];
        sysInfoProc.running = true;
    }

    property Process copyProc: Process {}
    property Timer copiedResetTimer: Timer {
        interval: 1600
        repeat: false
        onTriggered: root.summaryCopied = false
    }

    function copySystemSummary() {
        let storageLine = storageModel;
        if (storageVolumes && storageVolumes.length > 0) {
            const volLabels = [];
            for (let i = 0; i < storageVolumes.length; ++i) {
                if (storageVolumes[i] && storageVolumes[i].label) {
                    volLabels.push(storageVolumes[i].label);
                }
            }
            if (volLabels.length > 0) {
                storageLine += " · " + volLabels.join(" | ");
            }
        } else if (storageDetail) {
            storageLine += " · " + storageDetail;
        }
        const lines = [
            distroPretty + " " + archName + " · " + umbrielVersion + " · " + quickshellVersion + " (Wayland)",
            "Kernel: " + kernelVersion,
            "CPU: " + cpuModel + (cpuDetail ? (" (" + cpuDetail + ")") : ""),
            "GPU: " + gpuModel + (gpuDetail ? (" (" + gpuDetail + ")") : ""),
            "RAM: " + ramTotal + (ramDetail ? (" · " + ramDetail) : ""),
            "Placa base: " + boardModel + (boardDetail ? (" · " + boardDetail) : ""),
            "Almacenamiento: " + storageLine,
            "Pantalla: " + (displaySummary || "—") + (displayDetail ? (" · " + displayDetail) : "")
        ];
        copyProc.running = false;
        copyProc.command = ["wl-copy", "--", lines.join("\n")];
        copyProc.running = true;
        summaryCopied = true;
        copiedResetTimer.restart();
        showFeedbackSuccess(Strings.settingsSpecsCopied);
    }
}
