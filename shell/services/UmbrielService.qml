pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var workspaces: []
    property var allWindows: []
    property var allWindowsById: ({})
    property var visibleWindows: []
    property var focusedWindowsByOutput: ({})
    property var focusedWindow: null
    property string _lastFocusedWorkspaceId: ""

    // Pure floating MRU & creation-order window tracking (event-driven via umbriel subscribe, 0% idle CPU)
    property var mruWindowIds: []
    property var _windowCreationOrder: ({})
    property int _windowCreationSeq: 0
    property string _lastWindowsUiSig: ""
    readonly property string layoutToolPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-layout-tool";
    }

    function activeWorkspaceForOutput(outputName) {
        const list = workspacesForOutput(outputName);
        for (let i = 0; i < list.length; ++i) {
            const ws = list[i];
            if (ws && (ws.focused || ws.active)) {
                return ws;
            }
        }
        return list.length > 0 ? list[0] : null;
    }

    function activeWorkspace() {
        for (let i = 0; i < root.workspaces.length; ++i) {
            const ws = root.workspaces[i];
            if (ws && ws.focused) {
                return ws;
            }
        }
        for (let j = 0; j < root.workspaces.length; ++j) {
            const ws2 = root.workspaces[j];
            if (ws2 && ws2.active) {
                return ws2;
            }
        }
        return root.workspaces.length > 0 ? root.workspaces[0] : null;
    }

    function workspaceWindowsForOutput(outputName) {
        const ws = activeWorkspaceForOutput(outputName);
        if (!ws) {
            return [];
        }
        const out = [];
        for (let i = 0; i < root.allWindows.length; ++i) {
            const w = root.allWindows[i];
            if (w && w.workspace === ws.id && !w.pinned) {
                out.push(w);
            }
        }
        out.sort(function(a, b) {
            const oa = (root._windowCreationOrder[a.id] !== undefined) ? root._windowCreationOrder[a.id] : 999999;
            const ob = (root._windowCreationOrder[b.id] !== undefined) ? root._windowCreationOrder[b.id] : 999999;
            return oa - ob;
        });
        return out;
    }

    function mruWindowsForActiveWorkspace() {
        const ws = activeWorkspace();
        if (!ws) {
            return [];
        }
        const inWs = [];
        for (let i = 0; i < root.allWindows.length; ++i) {
            const w = root.allWindows[i];
            if (w && w.workspace === ws.id && !w.pinned) {
                inWs.push(w);
            }
        }
        const rank = {};
        for (let r = 0; r < root.mruWindowIds.length; ++r) {
            rank[root.mruWindowIds[r]] = r;
        }
        inWs.sort(function(a, b) {
            if (a.focused && !a.minimized) return -1;
            if (b.focused && !b.minimized) return 1;
            const ra = (rank[a.id] !== undefined) ? rank[a.id] : 999999;
            const rb = (rank[b.id] !== undefined) ? rank[b.id] : 999999;
            if (ra !== rb) return ra - rb;
            if (a.minimized !== b.minimized) return a.minimized ? 1 : -1;
            return a.x - b.x;
        });
        return inWs;
    }

    function focusWindow(winId) {
        if (!winId || winId.length === 0) {
            return;
        }
        Quickshell.execDetached(["umbriel", "msg", "window-focus", String(winId)]);
    }

    function focusOrRestoreWindow(winId) {
        if (!winId || winId.length === 0) {
            return;
        }
        const info = root.allWindowsById[winId];
        if (info && info.minimized) {
            Quickshell.execDetached([layoutToolPath, "focus-window", String(winId)]);
        } else {
            Quickshell.execDetached(["umbriel", "msg", "window-focus", String(winId)]);
        }
    }

    function minimizeWindow(winId) {
        if (!winId || winId.length === 0) {
            return;
        }
        Quickshell.execDetached([layoutToolPath, "minimize-window", String(winId)]);
    }

    function restoreWindow(winId) {
        if (!winId || winId.length === 0) {
            return;
        }
        Quickshell.execDetached([layoutToolPath, "restore-window", String(winId)]);
    }

    function toggleMaximizeWindow(winId) {
        if (!winId || winId.length === 0) {
            return;
        }
        Quickshell.execDetached([layoutToolPath, "toggle-maximize-window", String(winId)]);
    }

    function closeWindow(winId) {
        if (!winId || winId.length === 0) {
            return;
        }
        Quickshell.execDetached([layoutToolPath, "close-window", String(winId)]);
    }

    function recomputeFocusedWindows() {
        const byOutput = {};
        let globalFocused = null;
        const activeWsByOutput = {};
        let focusedWs = null;

        for (let i = 0; i < root.workspaces.length; ++i) {
            const ws = root.workspaces[i];
            if (!ws) {
                continue;
            }
            if (ws.active && ws.output) {
                activeWsByOutput[ws.output] = ws;
            }
            if (ws.focused) {
                focusedWs = ws;
            }
        }

        const outputs = Object.keys(activeWsByOutput);
        if (outputs.length > 0) {
            for (let i = 0; i < outputs.length; ++i) {
                const out = outputs[i];
                const ws = activeWsByOutput[out];
                const focusId = (ws.focused_window || "").trim();
                let resolved = null;

                if (focusId.length > 0 && root.allWindowsById[focusId]) {
                    resolved = root.allWindowsById[focusId];
                } else if (ws.window_count > 0) {
                    for (let j = 0; j < root.allWindows.length; ++j) {
                        const w = root.allWindows[j];
                        if (w && w.workspace === ws.id && w.focused && w.visible) {
                            resolved = w;
                            break;
                        }
                    }
                }

                // Explicitly store null when the active workspace is empty so stale titles clear immediately
                byOutput[out] = resolved;
                if (focusedWs && focusedWs.id === ws.id) {
                    globalFocused = resolved;
                }
            }
        } else {
            for (let i = 0; i < root.allWindows.length; ++i) {
                const w = root.allWindows[i];
                if (w && w.focused && w.visible) {
                    if (w.output.length > 0) {
                        byOutput[w.output] = w;
                    }
                    globalFocused = w;
                }
            }
        }

        root.focusedWindowsByOutput = byOutput;
        root.focusedWindow = globalFocused;
    }

    function prettifyAppId(appId) {
        if (!appId || appId.length === 0) {
            return "";
        }
        const segments = appId.split(".");
        const base = segments[segments.length - 1] || appId;
        return base.charAt(0).toUpperCase() + base.slice(1);
    }

    // O(1) app metadata index rebuilt only when LauncherService.applications changes
    readonly property var appMetaIndex: {
        const idx = {};
        const apps = LauncherService.applications || [];
        for (let i = 0; i < apps.length; ++i) {
            const entry = apps[i];
            if (!entry) {
                continue;
            }
            const meta = {
                appName: entry.name || "",
                iconPath: (entry.iconPath && entry.iconPath.length > 0)
                    ? entry.iconPath
                    : (entry.icon ? Quickshell.iconPath(entry.icon, true) : "")
            };
            const entryId = (entry.id || "").toLowerCase();
            const startup = (entry.startupClass || "").toLowerCase();
            const name = (entry.name || "").toLowerCase();

            if (entryId.length > 0) {
                if (!idx[entryId]) {
                    idx[entryId] = meta;
                }
                const baseId = entryId.endsWith(".desktop") ? entryId.slice(0, -8) : entryId;
                if (baseId.length > 0 && !idx[baseId]) {
                    idx[baseId] = meta;
                }
                // Snap desktop files are named "<snap>_<app>" while the window app_id is usually
                // just "<app>" (e.g. brave_brave.desktop -> app_id "brave"), and their
                // StartupWMClass often belongs to the non-snap build. Index the app part too.
                const snapSep = baseId.indexOf("_");
                if (snapSep > 0 && snapSep < baseId.length - 1) {
                    const snapApp = baseId.slice(snapSep + 1);
                    if (!idx[snapApp]) {
                        idx[snapApp] = meta;
                    }
                }
            }
            if (startup.length > 0 && !idx[startup]) {
                idx[startup] = meta;
            }
            if (name.length > 0 && !idx[name]) {
                idx[name] = meta;
            }
        }
        return idx;
    }

    function resolveAppMeta(appId, winTitle) {
        const cleanId = (appId || "").trim();
        if (cleanId.length === 0) {
            return { appName: "", iconPath: "", svgIcon: "" };
        }

        const lower = cleanId.toLowerCase();
        if (lower === "org.quickshell" || lower === "quickshell" || lower === "kj-shell") {
            const titleClean = (winTitle || "").trim();
            const titleLow = titleClean.toLowerCase();
            if (titleLow === "archivos" || titleLow === "files") {
                return {
                    appName: titleClean || Strings.filesTitle,
                    iconPath: "",
                    svgIcon: "folder"
                };
            }
            if (titleLow === "configuración" || titleLow === "configuracion" || titleLow === "settings") {
                return {
                    appName: titleClean || Strings.settingsTitle,
                    iconPath: "",
                    svgIcon: "settings"
                };
            }
            if (titleLow === "galería" || titleLow === "galeria" || titleLow === "gallery"
                || titleLow.indexOf("galería ·") === 0 || titleLow.indexOf("gallery ·") === 0) {
                return {
                    appName: titleClean || Strings.mediaViewerTitle,
                    iconPath: "",
                    svgIcon: "image"
                };
            }
            return {
                appName: titleClean.length > 0 ? titleClean : "kj-shell",
                iconPath: "",
                svgIcon: "kj-logo"
            };
        }

        const hit = root.appMetaIndex[lower] || root.appMetaIndex[lower + ".desktop"];
        if (hit) {
            return {
                appName: hit.appName || prettifyAppId(cleanId),
                iconPath: hit.iconPath,
                svgIcon: ""
            };
        }

        return {
            appName: prettifyAppId(cleanId),
            iconPath: "",
            svgIcon: ""
        };
    }

    function handleEvent(rawLine) {
        const line = (rawLine || "").trim();
        if (line.length === 0) {
            return;
        }

        try {
            const payload = JSON.parse(line);
            if (!payload || !Array.isArray(payload.data)) {
                return;
            }

            if (payload.event === "workspaces") {
                const list = payload.data.slice();
                list.sort(function(a, b) {
                    return (a.index || 0) - (b.index || 0);
                });
                root.workspaces = list;
                root.recomputeFocusedWindows();
                // Close any open island popover if the user switches workspace via shortcut
                for (let k = 0; k < list.length; ++k) {
                    const wsItem = list[k];
                    if (wsItem && wsItem.focused) {
                        if (root._lastFocusedWorkspaceId.length > 0 && root._lastFocusedWorkspaceId !== wsItem.id) {
                            ControlCenterService.closeAllPopovers();
                        }
                        root._lastFocusedWorkspaceId = wsItem.id;
                        break;
                    }
                }
            } else if (payload.event === "windows") {
                const all = [];
                const byId = {};
                const vis = [];

                for (let i = 0; i < payload.data.length; ++i) {
                    const win = payload.data[i];
                    if (!win) {
                        continue;
                    }
                    const meta = root.resolveAppMeta(win.app_id, win.title);
                    const info = {
                        id: win.id || "",
                        appId: win.app_id || "",
                        appName: meta.appName,
                        iconPath: meta.iconPath,
                        svgIcon: meta.svgIcon || "",
                        title: (win.title || "").trim(),
                        output: win.output || "",
                        workspace: win.workspace || "",
                        focused: Boolean(win.focused),
                        floating: Boolean(win.floating),
                        minimized: Boolean(win.minimized),
                        pinned: Boolean(win.pinned),
                        column: win.column || 0,
                        row: win.row || 0,
                        visible: Boolean(win.visible) && !Boolean(win.minimized),
                        x: win.x || 0,
                        y: win.y || 0,
                        w: win.w || 0,
                        h: win.h || 0
                    };

                    all.push(info);
                    if (info.id.length > 0) {
                        byId[info.id] = info;
                    }

                    if (info.visible && info.w > 0 && info.h > 0) {
                        vis.push(info);
                    }
                }

                // Compute UI-relevant signature so geometry-only drag/resize events never churn QML bindings
                let uiSigParts = [];
                for (let u = 0; u < all.length; ++u) {
                    const wu = all[u];
                    uiSigParts.push(
                        wu.id + "|" + wu.workspace + "|" + (wu.focused ? "1" : "0")
                        + "|" + (wu.minimized ? "1" : "0") + "|" + (wu.pinned ? "1" : "0")
                        + "|" + wu.appId + "|" + wu.title
                    );
                }
                const nextUiSig = uiSigParts.join("\n");

                if (nextUiSig === root._lastWindowsUiSig) {
                    if (CaptureService.overlayOpen) {
                        root.visibleWindows = vis;
                    }
                    return;
                }
                root.allWindowsById = byId;
                root.visibleWindows = vis;
                root._lastWindowsUiSig = nextUiSig;

                // Update creation-order map (preserves open order in TopBar even after snapping/moving)
                const nextCreation = {};
                let seq = root._windowCreationSeq;
                for (let c = 0; c < all.length; ++c) {
                    const cid = all[c] ? all[c].id : "";
                    if (!cid) {
                        continue;
                    }
                    if (root._windowCreationOrder[cid] !== undefined) {
                        nextCreation[cid] = root._windowCreationOrder[cid];
                    } else {
                        seq += 1;
                        nextCreation[cid] = seq;
                    }
                }
                root._windowCreationSeq = seq;
                root._windowCreationOrder = nextCreation;

                root.allWindows = all;
                root.recomputeFocusedWindows();

                // Update event-driven MRU history (0% idle CPU, zero polling)
                let nextMru = [];
                let focusedId = "";
                for (let f = 0; f < all.length; ++f) {
                    if (all[f] && all[f].focused && !all[f].minimized && all[f].id) {
                        focusedId = all[f].id;
                        break;
                    }
                }
                if (focusedId.length > 0) {
                    nextMru.push(focusedId);
                }
                for (let r = 0; r < root.mruWindowIds.length; ++r) {
                    const prevId = root.mruWindowIds[r];
                    if (prevId && prevId !== focusedId && byId[prevId]) {
                        nextMru.push(prevId);
                    }
                }
                const seen = {};
                for (let s = 0; s < nextMru.length; ++s) {
                    seen[nextMru[s]] = true;
                }
                for (let m = 0; m < all.length; ++m) {
                    const wId = all[m] ? all[m].id : "";
                    if (wId && !seen[wId]) {
                        nextMru.push(wId);
                        seen[wId] = true;
                    }
                }
                root.mruWindowIds = nextMru;
            }
        } catch (err) {
            // Ignore malformed or partial JSON lines
        }
    }

    function workspacesForOutput(outputName) {
        if (!outputName || outputName.length === 0) {
            return root.workspaces;
        }

        const filtered = [];
        for (let i = 0; i < root.workspaces.length; ++i) {
            const ws = root.workspaces[i];
            if (ws && ws.output === outputName) {
                filtered.push(ws);
            }
        }
        return filtered.length > 0 ? filtered : root.workspaces;
    }

    function focusedWindowForOutput(outputName) {
        if (outputName && Object.prototype.hasOwnProperty.call(root.focusedWindowsByOutput, outputName)) {
            return root.focusedWindowsByOutput[outputName];
        }
        return root.focusedWindow;
    }

    function visibleWindowsForOutput(outputName) {
        if (!outputName || outputName.length === 0) {
            return root.visibleWindows;
        }
        const filtered = [];
        for (let i = 0; i < root.visibleWindows.length; ++i) {
            const win = root.visibleWindows[i];
            if (win && win.output === outputName) {
                filtered.push(win);
            }
        }
        return filtered.length > 0 ? filtered : root.visibleWindows;
    }

    function switchToIndex(index) {
        const num = parseInt(index, 10);
        if (isNaN(num) || num < 1) {
            return;
        }
        Quickshell.execDetached(["umbriel", "msg", "workspace-switch", "--index", String(num)]);
    }

    // Single persistent event-driven stream for both workspaces and windows (0% idle CPU)
    property Process subscriber: Process {
        command: ["umbriel", "subscribe", "workspaces,windows"]
        running: true

        stdout: SplitParser {
            onRead: function(data) {
                root.handleEvent(data);
            }
        }
    }
}
