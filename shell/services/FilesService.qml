pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../i18n"

// Lazy file manager service (0% idle CPU; event-driven udevadm block hotplug watcher)
QtObject {
    id: root

    property bool open: false
    property string currentPath: ""
    property string parentPath: "/"
    property string homePath: Quickshell.env("HOME") || "/home"
    property string trashPath: ""
    property bool isTrash: false
    property bool truncated: false
    property bool loading: false

    property var places: []
    property var devices: []
    property string busyDevice: ""
    property bool _devicesInitialized: false
    property var _knownDevices: ({})
    property var items: []
    property var selectedPaths: []
    property int focusIndex: -1
    property int anchorIndex: -1
    property var backStack: []
    property var forwardStack: []

    property string filterQuery: ""
    property bool searching: false
    property var searchResults: []
    property bool searchTruncated: false
    property string _searchForQuery: ""
    readonly property bool isSearchActive: (root.filterQuery || "").trim().length > 0
    property bool showHidden: false
    property string sortBy: "name" // "name" | "size" | "mtime" | "type"
    property bool sortDesc: false
    // Zoom levels: 0 = List, 1 = Grid S, 2 = Grid M, 3 = Grid L, 4 = Grid XL
    property int zoomLevel: 0
    readonly property string viewMode: zoomLevel === 0 ? "list" : "grid"

    // Internal clipboard
    property var clipboardPaths: []
    property string clipboardMode: "" // "" | "copy" | "cut"

    // Streaming background task (extract / compress)
    property bool taskBusy: false
    property int taskProgress: 0
    property string taskLabel: ""
    property string taskCurrentItem: ""

    // Inline confirmation prompts
    property string pendingExecPath: ""
    property string pendingExecName: ""
    property string pendingPasswordArchive: ""
    property string pendingPasswordDest: ""

    // Ephemeral feedback pill (anti-flash 250ms + 2.6s hold, zero idle activity)
    property string feedbackText: ""
    property string feedbackKind: "success" // "success" | "error" | "info"
    property bool feedbackVisible: false

    readonly property string toolPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-files-tool";
    }

    readonly property var filteredItems: {
        const q = (root.filterQuery || "").trim().toLowerCase();
        if (q.length === 0) {
            return root.items || [];
        }
        if (root._searchForQuery === q) {
            return root.searchResults || [];
        }
        // Instant local matches while debounced recursive search runs
        const list = root.items || [];
        const tokens = q.split(/\s+/);
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const it = list[i];
            if (!it || !it.name) {
                continue;
            }
            const low = it.name.toLowerCase();
            let ok = true;
            for (let t = 0; t < tokens.length; ++t) {
                if (tokens[t].length > 0 && low.indexOf(tokens[t]) === -1) {
                    ok = false;
                    break;
                }
            }
            if (ok) {
                out.push(it);
            }
        }
        return out;
    }

    // Debounced recursive search (0% idle CPU; cancels in-flight process on each keystroke)
    property Timer searchDebounceTimer: Timer {
        interval: 220
        repeat: false
        running: false
        onTriggered: root._runSearch()
    }

    property Process searchProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                root.searching = false;
                const activeQ = (root.filterQuery || "").trim().toLowerCase();
                if (activeQ.length === 0) {
                    return;
                }
                try {
                    const d = JSON.parse((this.text || "").trim() || "{}");
                    if (d.ok && Array.isArray(d.items) && (d.query || "").trim().toLowerCase() === activeQ) {
                        root.searchResults = d.items;
                        root.searchTruncated = Boolean(d.truncated);
                        root._searchForQuery = activeQ;
                    }
                } catch (err) {
                    // Ignore malformed search output
                }
            }
        }
        onExited: root.searching = false
    }

    function _runSearch() {
        const q = (root.filterQuery || "").trim();
        if (!root.open || q.length === 0 || root.currentPath.length === 0) {
            if (searchProc.running) {
                searchProc.running = false;
            }
            root.searching = false;
            root.searchResults = [];
            root.searchTruncated = false;
            root._searchForQuery = "";
            return;
        }
        if (searchProc.running) {
            searchProc.running = false;
        }
        const args = [root.toolPath, "search", "--limit", "300"];
        if (root.showHidden) {
            args.push("--hidden");
        }
        args.push("--", root.currentPath, q);
        root.searching = true;
        searchProc.command = args;
        searchProc.running = true;
    }

    onFilterQueryChanged: {
        const q = (root.filterQuery || "").trim();
        if (q.length === 0) {
            searchDebounceTimer.stop();
            if (searchProc.running) {
                searchProc.running = false;
            }
            root.searching = false;
            root.searchResults = [];
            root.searchTruncated = false;
            root._searchForQuery = "";
        } else {
            searchDebounceTimer.restart();
        }
    }

    onOpenChanged: {
        if (!root.open) {
            searchDebounceTimer.stop();
            if (searchProc.running) {
                searchProc.running = false;
            }
            root.searching = false;
            root.filterQuery = "";
            root.searchResults = [];
            root.searchTruncated = false;
            root._searchForQuery = "";
        }
    }

    property Timer feedbackHideTimer: Timer {
        interval: 2600
        repeat: false
        running: false
        onTriggered: root.feedbackVisible = false
    }

    // Coalesces rapid udev block events (multi-partition USB sticks) into a single refresh
    property Timer deviceDebounceTimer: Timer {
        interval: 450
        repeat: false
        running: false
        onTriggered: root.refreshDevices(false)
    }

    // Coalesces bursts of inotify directory events (e.g. screenshots, file copies) into one silent refresh
    property Timer dirWatchDebounceTimer: Timer {
        interval: 180
        repeat: false
        running: false
        onTriggered: root._refreshSilent()
    }

    // Active-only Linux inotify watcher (runs ONLY while FilesWindow is open; 0% idle CPU in kernel sleep)
    property Process dirWatcherProc: Process {
        command: [root.toolPath, "watch"]
        running: root.open
        stdinEnabled: true

        onStarted: {
            if (root.currentPath.length > 0) {
                root.dirWatcherProc.write(root.currentPath + "\n");
            }
        }

        stdout: SplitParser {
            onRead: function(line) {
                if (!root.open || root.taskBusy) {
                    return;
                }
                const trimmed = (line || "").trim();
                if (trimmed.length === 0) {
                    return;
                }
                try {
                    const ev = JSON.parse(trimmed);
                    if (ev.type === "changed") {
                        if (ev.deleted) {
                            root.dirWatchDebounceTimer.stop();
                            root.navigate(root.parentPath || root.homePath, false);
                        } else {
                            root.dirWatchDebounceTimer.restart();
                        }
                    }
                } catch (err) {
                    // Ignore malformed watcher output
                }
            }
        }
    }

    onCurrentPathChanged: {
        if (root.open && dirWatcherProc.running && root.currentPath.length > 0) {
            dirWatcherProc.write(root.currentPath + "\n");
        }
    }

    // Kernel-event-driven hotplug watcher (sleeps in kernel at 0.00% idle CPU)
    property Process udevWatcherProc: Process {
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=block"]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                const s = (line || "").toLowerCase();
                if (s.indexOf(" add ") !== -1 || s.indexOf(" remove ") !== -1 || s.indexOf(" change ") !== -1) {
                    root.deviceDebounceTimer.restart();
                }
            }
        }
    }

    property bool _devicesSilentScan: true
    property Process devicesProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse((this.text || "").trim() || "{}");
                    if (d.ok && Array.isArray(d.devices)) {
                        root._applyDevicesSnapshot(d.devices, root._devicesSilentScan);
                    }
                } catch (err) {
                    // Ignore parse errors
                }
            }
        }
    }

    property string _mountOpKind: "" // "mount" | "unmount"
    property string _mountOpDev: ""
    property string _mountOpLabel: ""
    property bool _mountOpNavigate: false
    property Process mountProc: Process {
        onExited: root.busyDevice = ""
        stdout: StdioCollector {
            onStreamFinished: {
                const kind = root._mountOpKind;
                const lbl = root._mountOpLabel;
                const navAfter = root._mountOpNavigate;
                root.busyDevice = "";
                root._mountOpKind = "";
                root._mountOpDev = "";
                root._mountOpLabel = "";
                root._mountOpNavigate = false;

                try {
                    const d = JSON.parse((this.text || "").trim() || "{}");
                    if (d.ok) {
                        if (kind === "mount") {
                            root.showFeedback(Strings.filesDeviceMounted, "success");
                            root.refreshDevices(true);
                            if (navAfter && d.mountPoint) {
                                if (!root.open) {
                                    root.openWindow(d.mountPoint);
                                } else {
                                    root.navigate(d.mountPoint, true);
                                }
                            }
                        } else if (kind === "unmount") {
                            const msg = d.ejected ? Strings.filesDeviceEjected : Strings.filesDeviceUnmounted;
                            root.showFeedback(msg, "success");
                            NotificationService.notify(
                                Strings.filesTitle,
                                lbl || Strings.filesDevices,
                                msg
                            );
                            root.refreshDevices(true);
                        }
                    } else if (d.error) {
                        root.showFeedback(d.error, "error");
                        NotificationService.notify(
                            Strings.filesTitle,
                            lbl || Strings.filesDevices,
                            d.error,
                            { critical: true }
                        );
                    }
                } catch (err) {
                    root.showFeedback(Strings.filesDeviceOpError, "error");
                }
            }
        }
    }

    Component.onCompleted: refreshDevices(true)

    function _isInsidePath(curPath, basePath) {
        if (!curPath || !basePath) {
            return false;
        }
        const b = basePath.length > 1 && basePath.endsWith("/") ? basePath.slice(0, -1) : basePath;
        return curPath === b || curPath.indexOf(b + "/") === 0;
    }

    function _applyDevicesSnapshot(nextList, silent) {
        const prevMap = root._knownDevices || {};
        const nextMap = {};
        for (let i = 0; i < nextList.length; ++i) {
            const dev = nextList[i];
            if (dev && dev.devPath) {
                nextMap[dev.devPath] = dev;
            }
        }

        if (root._devicesInitialized && !silent) {
            // Detect newly connected removable drives
            for (let j = 0; j < nextList.length; ++j) {
                const cur = nextList[j];
                if (cur && cur.devPath && cur.removable && !prevMap[cur.devPath]) {
                    const detail = cur.sizeText ? (cur.label + " · " + cur.sizeText) : cur.label;
                    NotificationService.notify(
                        Strings.filesTitle,
                        Strings.filesDeviceConnectedTitle,
                        detail,
                        { openFilesDevice: cur.devPath }
                    );
                }
            }

            // Detect removed drives and rescue currentPath if browsing inside one
            const prevKeys = Object.keys(prevMap);
            for (let k = 0; k < prevKeys.length; ++k) {
                const pDev = prevMap[prevKeys[k]];
                if (pDev && !nextMap[pDev.devPath]) {
                    if (root.open && pDev.path && root._isInsidePath(root.currentPath, pDev.path)) {
                        root.navigate(root.homePath, false);
                    }
                    if (pDev.removable) {
                        NotificationService.notify(
                            Strings.filesTitle,
                            Strings.filesDeviceRemovedTitle,
                            pDev.label || pDev.devPath
                        );
                    }
                }
            }
        }

        root._knownDevices = nextMap;
        root._devicesInitialized = true;
        root.devices = nextList;
    }

    function refreshDevices(silent) {
        if (devicesProc.running) {
            return;
        }
        root._devicesSilentScan = Boolean(silent);
        devicesProc.command = [root.toolPath, "devices"];
        devicesProc.running = true;
    }

    function openDevice(dev) {
        if (!dev || !dev.devPath) {
            return;
        }
        if (dev.mounted && dev.path && dev.path.length > 0) {
            if (!root.open) {
                root.openWindow(dev.path);
            } else {
                root.navigate(dev.path, true);
            }
            return;
        }
        mountDevice(dev.devPath, dev.label || dev.devPath, true);
    }

    function openDeviceByPath(devPath) {
        if (!devPath) {
            return;
        }
        const list = root.devices || [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].devPath === devPath) {
                openDevice(list[i]);
                return;
            }
        }
        mountDevice(devPath, devPath, true);
    }

    function mountDevice(devPath, label, navigateAfter) {
        if (!devPath || mountProc.running) {
            return;
        }
        root.busyDevice = devPath;
        root._mountOpKind = "mount";
        root._mountOpDev = devPath;
        root._mountOpLabel = label || devPath;
        root._mountOpNavigate = Boolean(navigateAfter);
        root.showFeedback(Strings.filesDeviceMounting, "info");
        mountProc.command = [root.toolPath, "mount", "--device", devPath];
        mountProc.running = true;
    }

    function mountIso(isoPath, label) {
        if (!isoPath || mountProc.running) {
            return;
        }
        root.busyDevice = isoPath;
        root._mountOpKind = "mount";
        root._mountOpDev = isoPath;
        root._mountOpLabel = label || isoPath;
        root._mountOpNavigate = true;
        root.showFeedback(Strings.filesDeviceMounting, "info");
        mountProc.command = [root.toolPath, "mount-iso", "--path", isoPath];
        mountProc.running = true;
    }

    function ejectDevice(dev) {
        if (!dev || !dev.devPath || mountProc.running) {
            return;
        }
        // Leave the mountpoint before unmounting so FilesWindow never holds it busy
        if (root.open && dev.path && root._isInsidePath(root.currentPath, dev.path)) {
            root.navigate(root.homePath, false);
        }
        root.busyDevice = dev.devPath;
        root._mountOpKind = "unmount";
        root._mountOpDev = dev.devPath;
        root._mountOpLabel = dev.label || dev.devPath;
        root._mountOpNavigate = false;
        root.showFeedback(Strings.filesDeviceUnmounting, "info");
        const args = [root.toolPath, "unmount", "--device", dev.devPath];
        if (dev.removable) {
            args.push("--eject");
        }
        mountProc.command = args;
        mountProc.running = true;
    }

    function showFeedback(text, kind) {
        root.feedbackText = text || "";
        root.feedbackKind = kind || "success";
        root.feedbackVisible = root.feedbackText.length > 0;
        if (root.feedbackVisible) {
            feedbackHideTimer.restart();
        }
    }

    function openWindow(targetPath) {
        const dest = (targetPath && String(targetPath).trim().length > 0)
            ? String(targetPath).trim()
            : (root.currentPath.length > 0 ? root.currentPath : root.homePath);
        root.open = true;
        loadPlaces();
        navigate(dest, false);
    }

    function closeWindow() {
        if (root.taskBusy) {
            cancelTask();
        }
        if (listProc.running) {
            listProc.running = false;
        }
        dirWatchDebounceTimer.stop();
        root.open = false;
        root.pendingExecPath = "";
        root.pendingExecName = "";
        root.pendingPasswordArchive = "";
        root.pendingPasswordDest = "";
        root.filterQuery = "";
        root.selectedPaths = [];
    }

    function toggleWindow(targetPath) {
        if (root.open) {
            closeWindow();
        } else {
            openWindow(targetPath);
        }
    }

    // ========================================================================
    // Subprocesses (explicit argument arrays, zero shell)
    // ========================================================================
    property Process placesProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse((this.text || "").trim() || "{}");
                    if (d.ok) {
                        if (d.home) root.homePath = d.home;
                        if (d.trashPath) root.trashPath = d.trashPath;
                        root.places = Array.isArray(d.places) ? d.places : [];
                        if (Array.isArray(d.devices)) {
                            root._applyDevicesSnapshot(d.devices, true);
                        }
                    }
                } catch (err) {
                    // Ignore parse errors
                }
            }
        }
    }

    property bool _silentListRefresh: false
    property Process listProc: Process {
        onExited: root.loading = false
        stdout: StdioCollector {
            onStreamFinished: {
                const wasSilent = root._silentListRefresh;
                root._silentListRefresh = false;
                root.loading = false;
                try {
                    const d = JSON.parse((this.text || "").trim() || "{}");
                    if (d.ok) {
                        const prevPath = root.currentPath;
                        const nextPath = d.path || root.currentPath;
                        const nextItems = Array.isArray(d.items) ? d.items : [];
                        root.currentPath = nextPath;
                        root.parentPath = d.parent || "/";
                        root.isTrash = Boolean(d.isTrash);
                        root.truncated = Boolean(d.truncated);
                        root.items = nextItems;
                        if (wasSilent && prevPath === nextPath && root.selectedPaths.length > 0) {
                            // Keep still-existing selected paths intact on live background sync
                            const validSet = {};
                            for (let i = 0; i < nextItems.length; ++i) {
                                if (nextItems[i] && nextItems[i].path) {
                                    validSet[nextItems[i].path] = true;
                                }
                            }
                            const kept = [];
                            for (let j = 0; j < root.selectedPaths.length; ++j) {
                                if (validSet[root.selectedPaths[j]]) {
                                    kept.push(root.selectedPaths[j]);
                                }
                            }
                            root.selectedPaths = kept;
                        } else {
                            root.selectedPaths = [];
                            root.focusIndex = -1;
                            root.anchorIndex = -1;
                        }
                    } else if (d.error && !wasSilent) {
                        root.showFeedback(d.error, "error");
                    }
                } catch (err) {
                    if (!wasSilent) {
                        root.showFeedback(Strings.filesReadDirError, "error");
                    }
                }
            }
        }
    }

    property string _pendingOpLabel: ""
    property Process opProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse((this.text || "").trim() || "{}");
                    if (d.ok) {
                        if (d.requires_confirm && d.reason === "executable") {
                            root.pendingExecPath = d.path || "";
                            root.pendingExecName = d.name || "";
                            return;
                        }
                        if (d.isDir && d.path) {
                            root.navigate(d.path, true);
                            return;
                        }
                        if (root._pendingOpLabel.length > 0) {
                            root.showFeedback(root._pendingOpLabel, "success");
                            root._pendingOpLabel = "";
                        }
                        if (!d.opened) {
                            root.refresh();
                        }
                    } else if (d.error) {
                        root.showFeedback(d.error, "error");
                    }
                } catch (err) {
                    // Ignore
                }
            }
        }
    }

    property string _pendingTaskPassword: ""
    property string _pendingTaskArchive: ""
    property string _pendingTaskDest: ""
    property Process taskProc: Process {
        stdinEnabled: true

        onStarted: {
            if (root._pendingTaskPassword.length > 0) {
                taskProc.write(root._pendingTaskPassword + "\n");
                root._pendingTaskPassword = "";
            }
            taskProc.stdinEnabled = false;
        }

        stdout: SplitParser {
            onRead: function(line) {
                const trimmed = (line || "").trim();
                if (trimmed.length === 0) {
                    return;
                }
                try {
                    const ev = JSON.parse(trimmed);
                    if (ev.type === "progress") {
                        root.taskProgress = Math.max(0, Math.min(100, Number(ev.percent) || 0));
                        root.taskCurrentItem = ev.current || "";
                    } else if (ev.type === "done") {
                        root.taskBusy = false;
                        root.taskProgress = 100;
                        root.showFeedback(root.taskLabel + " · " + Strings.filesOpDone, "success");
                        root.refresh();
                    } else if (ev.type === "error") {
                        root.taskBusy = false;
                        if (ev.needs_password) {
                            root.pendingPasswordArchive = root._pendingTaskArchive;
                            root.pendingPasswordDest = root._pendingTaskDest;
                        } else if (!ev.cancelled) {
                            root.showFeedback(ev.message || Strings.filesOpError, "error");
                        } else {
                            root.showFeedback(Strings.filesOpCancelled, "info");
                        }
                    }
                } catch (err) {
                    // Ignore non-JSON lines
                }
            }
        }

        onExited: function(exitCode) {
            root._pendingTaskPassword = "";
            if (root.taskBusy) {
                root.taskBusy = false;
                if (exitCode !== 0 && root.pendingPasswordArchive.length === 0) {
                    root.showFeedback(Strings.filesOpStoppedCode + exitCode + ").", "error");
                }
            }
        }
    }

    function loadPlaces() {
        if (placesProc.running) {
            return;
        }
        placesProc.command = [root.toolPath, "places"];
        placesProc.running = true;
    }

    function navigate(pathStr, pushHistory) {
        const target = (pathStr || "").trim() || root.homePath;
        if (pushHistory !== false && root.currentPath.length > 0 && root.currentPath !== target) {
            const nextBack = root.backStack.slice();
            nextBack.push(root.currentPath);
            if (nextBack.length > 50) {
                nextBack.shift();
            }
            root.backStack = nextBack;
            root.forwardStack = [];
        }
        root.filterQuery = "";
        root._runList(target);
    }

    function _runList(targetDir, silent) {
        if (silent && listProc.running) {
            return;
        }
        if (listProc.running) {
            listProc.running = false;
        }
        const args = [root.toolPath, "list", "--sort", root.sortBy];
        if (root.showHidden) {
            args.push("--hidden");
        }
        if (root.sortDesc) {
            args.push("--desc");
        }
        args.push("--", targetDir);
        root._silentListRefresh = Boolean(silent);
        if (!silent) {
            root.loading = true;
        }
        listProc.command = args;
        listProc.running = true;
    }

    function _refreshSilent() {
        if (root.open && root.currentPath.length > 0 && !root.taskBusy) {
            root._runList(root.currentPath, true);
        }
    }

    function refresh() {
        if (root.currentPath.length > 0) {
            root._runList(root.currentPath, false);
        }
    }

    function goBack() {
        if (root.backStack.length === 0) {
            return;
        }
        const b = root.backStack.slice();
        const prev = b.pop();
        const f = root.forwardStack.slice();
        if (root.currentPath.length > 0) {
            f.push(root.currentPath);
            if (f.length > 50) {
                f.shift();
            }
        }
        root.backStack = b;
        root.forwardStack = f;
        root.filterQuery = "";
        root._runList(prev);
    }

    function goForward() {
        if (root.forwardStack.length === 0) {
            return;
        }
        const f = root.forwardStack.slice();
        const nxt = f.pop();
        const b = root.backStack.slice();
        if (root.currentPath.length > 0) {
            b.push(root.currentPath);
            if (b.length > 50) {
                b.shift();
            }
        }
        root.forwardStack = f;
        root.backStack = b;
        root.filterQuery = "";
        root._runList(nxt);
    }

    function goUp() {
        if (root.currentPath && root.currentPath !== "/") {
            navigate(root.parentPath || "/", true);
        }
    }

    function toggleHidden() {
        root.showHidden = !root.showHidden;
        refresh();
        if (root.isSearchActive) {
            root._searchForQuery = "";
            root._runSearch();
        }
    }

    function setSort(key) {
        if (root.sortBy === key) {
            root.sortDesc = !root.sortDesc;
        } else {
            root.sortBy = key;
            root.sortDesc = false;
        }
        refresh();
    }

    function toggleViewMode() {
        root.zoomLevel = (root.zoomLevel === 0) ? 2 : 0;
    }

    function zoomIn() {
        if (root.zoomLevel < 4) {
            root.zoomLevel += 1;
        }
    }

    function zoomOut() {
        if (root.zoomLevel > 0) {
            root.zoomLevel -= 1;
        }
    }

    function resetZoom() {
        root.zoomLevel = 0;
    }

    function isSelected(pathStr) {
        return root.selectedPaths.indexOf(pathStr) !== -1;
    }

    function selectSingle(pathStr, idx) {
        root.selectedPaths = pathStr ? [pathStr] : [];
        if (idx !== undefined && idx >= 0) {
            root.focusIndex = idx;
            root.anchorIndex = idx;
        } else {
            root.focusIndex = -1;
            root.anchorIndex = -1;
        }
    }

    function toggleSelect(pathStr, idx) {
        if (!pathStr) return;
        const arr = root.selectedPaths.slice();
        const pos = arr.indexOf(pathStr);
        if (pos >= 0) {
            arr.splice(pos, 1);
        } else {
            arr.push(pathStr);
        }
        root.selectedPaths = arr;
        if (idx !== undefined && idx >= 0) {
            root.focusIndex = idx;
            if (root.anchorIndex < 0) root.anchorIndex = idx;
        }
    }

    function selectRangeTo(targetIdx) {
        const list = root.filteredItems || [];
        if (list.length === 0 || targetIdx < 0 || targetIdx >= list.length) return;
        const anchor = (root.anchorIndex >= 0 && root.anchorIndex < list.length)
            ? root.anchorIndex
            : ((root.focusIndex >= 0 && root.focusIndex < list.length) ? root.focusIndex : 0);
        root.anchorIndex = anchor;
        root.focusIndex = targetIdx;
        const lo = Math.min(anchor, targetIdx);
        const hi = Math.max(anchor, targetIdx);
        const out = [];
        for (let i = lo; i <= hi; ++i) {
            if (list[i] && list[i].path) out.push(list[i].path);
        }
        root.selectedPaths = out;
    }

    function moveSelection(delta, extendSelection) {
        const list = root.filteredItems || [];
        if (list.length === 0) return -1;
        let nextIdx;
        if (root.focusIndex < 0) {
            nextIdx = delta >= 0 ? 0 : (list.length - 1);
        } else {
            nextIdx = Math.max(0, Math.min(list.length - 1, root.focusIndex + delta));
        }
        if (extendSelection) {
            selectRangeTo(nextIdx);
        } else {
            root.focusIndex = nextIdx;
            root.anchorIndex = nextIdx;
            root.selectedPaths = (list[nextIdx] && list[nextIdx].path) ? [list[nextIdx].path] : [];
        }
        return nextIdx;
    }

    function deletePermanentPaths(paths) {
        if (!paths || paths.length === 0 || opProc.running) {
            return;
        }
        root._pendingOpLabel = Strings.filesDeletedPermanent;
        const cmd = [root.toolPath, "delete-permanent", "--"];
        for (let i = 0; i < paths.length; ++i) {
            cmd.push(paths[i]);
        }
        opProc.command = cmd;
        opProc.running = true;
    }

    function selectAll() {
        const list = root.filteredItems || [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].path) {
                out.push(list[i].path);
            }
        }
        root.selectedPaths = out;
    }

    function openItem(item) {
        if (!item || !item.path) {
            return;
        }
        if (item.isDir) {
            navigate(item.path, true);
            return;
        }
        if (MediaService.isSupportedMediaPath(item.path)) {
            MediaService.openMedia(item.path, root.filteredItems);
            return;
        }
        if (opProc.running) {
            return;
        }
        root._pendingOpLabel = "";
        opProc.command = [root.toolPath, "open", "--", item.path];
        opProc.running = true;
    }

    function openExecutableConfirmed(pathStr) {
        root.pendingExecPath = "";
        root.pendingExecName = "";
        if (!pathStr || opProc.running) {
            return;
        }
        root._pendingOpLabel = "";
        opProc.command = [root.toolPath, "open", "--allow-text", "--", pathStr];
        opProc.running = true;
    }

    function createFolder(name) {
        if (!name || opProc.running) {
            return;
        }
        root._pendingOpLabel = Strings.filesFolderCreated;
        opProc.command = [root.toolPath, "mkdir", "--parent=" + root.currentPath, "--name=" + name];
        opProc.running = true;
    }

    function renamePath(pathStr, newName) {
        if (!pathStr || !newName || opProc.running) {
            return;
        }
        root._pendingOpLabel = Strings.filesRenamed;
        opProc.command = [root.toolPath, "rename", "--path=" + pathStr, "--new-name=" + newName];
        opProc.running = true;
    }

    function copySelected() {
        if (root.selectedPaths.length === 0) return;
        root.clipboardPaths = root.selectedPaths.slice();
        root.clipboardMode = "copy";
        root.showFeedback(Strings.filesCopiedClipboard + " (" + root.clipboardPaths.length + ")", "info");
    }

    function cutSelected() {
        if (root.selectedPaths.length === 0) return;
        root.clipboardPaths = root.selectedPaths.slice();
        root.clipboardMode = "cut";
        root.showFeedback(Strings.filesCutClipboard + " (" + root.clipboardPaths.length + ")", "info");
    }

    function paste() {
        if (root.clipboardPaths.length === 0 || !root.clipboardMode || opProc.running) {
            return;
        }
        const sub = root.clipboardMode === "cut" ? "move" : "copy";
        root._pendingOpLabel = root.clipboardMode === "cut" ? Strings.filesMovedHere : Strings.filesPastedHere;
        const cmd = [root.toolPath, sub, "--dest", root.currentPath, "--"];
        for (let i = 0; i < root.clipboardPaths.length; ++i) {
            cmd.push(root.clipboardPaths[i]);
        }
        if (root.clipboardMode === "cut") {
            root.clipboardPaths = [];
            root.clipboardMode = "";
        }
        opProc.command = cmd;
        opProc.running = true;
    }

    function trashPaths(paths) {
        if (!paths || paths.length === 0 || opProc.running) {
            return;
        }
        root._pendingOpLabel = Strings.filesMovedToTrash;
        const cmd = [root.toolPath, "trash", "--"];
        for (let i = 0; i < paths.length; ++i) {
            cmd.push(paths[i]);
        }
        opProc.command = cmd;
        opProc.running = true;
    }

    function restoreTrashPaths(paths) {
        if (!paths || paths.length === 0 || opProc.running) {
            return;
        }
        root._pendingOpLabel = Strings.filesRestored;
        const cmd = [root.toolPath, "restore-trash", "--"];
        for (let i = 0; i < paths.length; ++i) {
            cmd.push(paths[i]);
        }
        opProc.command = cmd;
        opProc.running = true;
    }

    function emptyTrash() {
        if (opProc.running) {
            return;
        }
        root._pendingOpLabel = Strings.filesTrashEmptied;
        opProc.command = [root.toolPath, "empty-trash"];
        opProc.running = true;
    }

    function copyPathToClipboard(pathStr) {
        if (!pathStr) return;
        Quickshell.execDetached(["wl-copy", "--", String(pathStr)]);
        root.showFeedback(Strings.filesPathCopied, "info");
    }

    function extractArchive(archivePath, destDir, password) {
        if (!archivePath || root.taskBusy) {
            return;
        }
        const dest = (destDir && destDir.length > 0) ? destDir : root.currentPath;
        root._pendingTaskArchive = archivePath;
        root._pendingTaskDest = dest;
        root._pendingTaskPassword = password || "";
        root.taskBusy = true;
        root.taskProgress = 0;
        root.taskLabel = Strings.filesExtracting;
        root.taskCurrentItem = "";
        const cmd = [root.toolPath, "extract", "--dest", dest];
        if (password && password.length > 0) {
            cmd.push("--password-stdin");
        }
        taskProc.stdinEnabled = true;
        cmd.push("--", archivePath);
        taskProc.command = cmd;
        taskProc.running = true;
    }

    function compressPaths(paths, zipName) {
        if (!paths || paths.length === 0 || root.taskBusy) {
            return;
        }
        root.taskBusy = true;
        root.taskProgress = 0;
        root.taskLabel = Strings.filesCompressing;
        root.taskCurrentItem = "";
        taskProc.stdinEnabled = false;
        const cmd = [root.toolPath, "compress", "--dest", root.currentPath];
        if (zipName && zipName.trim().length > 0) {
            cmd.push("--name=" + zipName.trim());
        }
        cmd.push("--");
        for (let i = 0; i < paths.length; ++i) {
            cmd.push(paths[i]);
        }
        taskProc.command = cmd;
        taskProc.running = true;
    }

    function cancelTask() {
        if (taskProc.running) {
            taskProc.signal(15);
        } else {
            root.taskBusy = false;
        }
    }

    function formatSize(bytes) {
        const n = Number(bytes) || 0;
        if (n < 1024) return n + " B";
        if (n < 1024 * 1024) return (n / 1024).toFixed(1) + " KB";
        if (n < 1024 * 1024 * 1024) return (n / (1024 * 1024)).toFixed(1) + " MB";
        return (n / (1024 * 1024 * 1024)).toFixed(2) + " GB";
    }

    function formatMtime(epochSec) {
        const s = Number(epochSec) || 0;
        if (s <= 0) return "";
        const d = new Date(s * 1000);
        const day = d.getDate() < 10 ? ("0" + d.getDate()) : String(d.getDate());
        const mon = (d.getMonth() + 1) < 10 ? ("0" + (d.getMonth() + 1)) : String(d.getMonth() + 1);
        const hr = d.getHours() < 10 ? ("0" + d.getHours()) : String(d.getHours());
        const mn = d.getMinutes() < 10 ? ("0" + d.getMinutes()) : String(d.getMinutes());
        return day + "/" + mon + " " + hr + ":" + mn;
    }

    function pathToFileUrl(p) {
        if (!p || p.length === 0 || !String(p).startsWith("/")) {
            return "";
        }
        return "file://" + String(p).split("/").map(function(seg) {
            return encodeURIComponent(seg);
        }).join("/");
    }

    function iconForCategory(cat) {
        if (cat === "folder") return "folder";
        if (cat === "archive") return "file-archive";
        if (cat === "image") return "image";
        if (cat === "video") return "film";
        if (cat === "audio") return "music";
        if (cat === "code") return "code";
        if (cat === "text") return "file-text";
        return "file";
    }
}
