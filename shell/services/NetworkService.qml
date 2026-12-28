pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool available: true
    property bool wifiEnabled: false
    property string connectionType: "none" // "ethernet" | "wifi" | "none"
    property string activeName: ""
    property string activeDevice: ""
    property var wifiNetworks: []
    property var savedWifiNames: ({})
    property bool scanning: false
    property bool scanCooldown: false
    property bool busy: false
    property string errorMessage: ""

    // Cooldown timer (10s one-shot) to avoid redundant Wi-Fi rescans on rapid open/close
    property Timer scanCooldownTimer: Timer {
        interval: 10000
        repeat: false
        onTriggered: root.scanCooldown = false
    }

    function splitEscapedColon(line) {
        const parts = [];
        let current = "";
        for (let i = 0; i < line.length; ++i) {
            const ch = line[i];
            if (ch === "\\" && i + 1 < line.length && line[i + 1] === ":") {
                current += ":";
                i += 1;
            } else if (ch === ":") {
                parts.push(current);
                current = "";
            } else {
                current += ch;
            }
        }
        parts.push(current);
        return parts;
    }

    // Event-driven NetworkManager monitor (0% idle CPU)
    property Process nmMonitor: Process {
        command: ["nmcli", "monitor"]
        running: true

        stdout: SplitParser {
            onRead: function() {
                refreshDebounce.restart();
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0) {
                root.available = false;
            }
        }
    }

    // Single-shot debounce timer for rapid NetworkManager state transitions
    property Timer refreshDebounce: Timer {
        interval: 350
        repeat: false
        onTriggered: root.refreshStatus()
    }

    property Process radioProcess: Process {
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const state = (this.text || "").trim().toLowerCase();
                root.wifiEnabled = (state === "enabled");
            }
        }
    }

    property Process activeProcess: Process {
        command: ["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show", "--active"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").split("\n");
                let foundType = "none";
                let foundName = "";
                let foundDevice = "";

                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i].trim();
                    if (line.length === 0) {
                        continue;
                    }
                    const cols = root.splitEscapedColon(line);
                    if (cols.length < 3) {
                        continue;
                    }
                    const name = cols[0];
                    const type = cols[1];
                    const device = cols[2];

                    if (type === "802-3-ethernet" || type === "ethernet") {
                        foundType = "ethernet";
                        foundName = name;
                        foundDevice = device;
                        break;
                    }
                    if ((type === "802-11-wireless" || type === "wifi") && foundType === "none") {
                        foundType = "wifi";
                        foundName = name;
                        foundDevice = device;
                    }
                }

                root.connectionType = foundType;
                root.activeName = foundName;
                root.activeDevice = foundDevice;
            }
        }
    }

    property Process savedProcess: Process {
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                const lines = (this.text || "").split("\n");
                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i].trim();
                    if (line.length === 0) {
                        continue;
                    }
                    const cols = root.splitEscapedColon(line);
                    if (cols.length >= 2 && (cols[1] === "802-11-wireless" || cols[1] === "wifi")) {
                        map[cols[0]] = true;
                    }
                }
                root.savedWifiNames = map;
                root.updateSavedFlags();
            }
        }
    }

    property Process wifiListProcess: Process {
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.parseWifiList(this.text || "");
            }
        }
        onExited: {
            root.scanning = false;
        }
    }

    readonly property string helperPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-settings-helper";
    }

    property string _pendingActionStdin: ""
    property Process actionProcess: Process {
        stdinEnabled: true
        onStarted: {
            if (root._pendingActionStdin.length > 0) {
                const payload = root._pendingActionStdin;
                root._pendingActionStdin = "";
                actionProcess.write(payload);
            }
            actionProcess.stdinEnabled = false;
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const err = (this.text || "").trim();
                if (err.length > 0) {
                    root.errorMessage = err;
                }
            }
        }
        onExited: {
            root._pendingActionStdin = "";
            root.busy = false;
            root.refresh();
        }
    }

    function updateSavedFlags() {
        const updated = [];
        for (let i = 0; i < root.wifiNetworks.length; ++i) {
            const item = root.wifiNetworks[i];
            updated.push({
                ssid: item.ssid,
                signal: item.signal,
                security: item.security,
                secured: item.secured,
                active: item.active,
                saved: Boolean(root.savedWifiNames[item.ssid])
            });
        }
        root.wifiNetworks = updated;
    }

    function parseWifiList(raw) {
        const lines = raw.split("\n");
        const bySsid = {};

        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i].trim();
            if (line.length === 0) {
                continue;
            }
            const cols = splitEscapedColon(line);
            if (cols.length < 4) {
                continue;
            }
            const inUse = cols[0] === "*";
            const ssid = cols[1].trim();
            const signal = parseInt(cols[2], 10) || 0;
            const security = cols[3].trim();

            if (ssid.length === 0) {
                continue;
            }

            const existing = bySsid[ssid];
            if (!existing || inUse || signal > existing.signal) {
                bySsid[ssid] = {
                    ssid: ssid,
                    signal: signal,
                    security: security,
                    secured: security.length > 0 && security !== "--",
                    active: inUse,
                    saved: Boolean(root.savedWifiNames[ssid])
                };
            }
        }

        const list = Object.keys(bySsid).map(function(key) {
            return bySsid[key];
        });

        list.sort(function(a, b) {
            if (a.active !== b.active) {
                return a.active ? -1 : 1;
            }
            if (a.saved !== b.saved) {
                return a.saved ? -1 : 1;
            }
            return b.signal - a.signal;
        });

        root.wifiNetworks = list;
    }

    function refreshStatus() {
        if (!available) {
            return;
        }
        if (!radioProcess.running) {
            radioProcess.running = true;
        }
        if (!activeProcess.running) {
            activeProcess.running = true;
        }
    }

    function refresh() {
        if (!available) {
            return;
        }
        // Keep errorMessage: actionProcess calls refresh() right after a failed action,
        // and clearing it here hid every connection error. runAction() and
        // onPopoverOpened() clear it instead.
        refreshStatus();
        if (!savedProcess.running) {
            savedProcess.running = true;
        }
        if (!wifiListProcess.running) {
            wifiListProcess.command = ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"];
            wifiListProcess.running = true;
        }
    }

    function onPopoverOpened() {
        if (!available) {
            return;
        }
        errorMessage = "";
        refreshStatus();
        if (!savedProcess.running) {
            savedProcess.running = true;
        }
        if (wifiEnabled && !scanning && !scanCooldown) {
            scanWifi(false);
        } else if (!wifiListProcess.running) {
            wifiListProcess.command = ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"];
            wifiListProcess.running = true;
        }
    }

    function scanWifi(force) {
        if (!available || scanning || !wifiEnabled) {
            return;
        }
        if (!force && scanCooldown) {
            return;
        }
        errorMessage = "";
        scanning = true;
        scanCooldown = true;
        scanCooldownTimer.restart();
        if (wifiListProcess.running) {
            wifiListProcess.running = false;
        }
        wifiListProcess.command = ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "yes"];
        wifiListProcess.running = true;
    }

    function runAction(cmd, stdinPayload) {
        if (!available || busy) {
            return;
        }
        errorMessage = "";
        busy = true;
        root._pendingActionStdin = stdinPayload || "";
        actionProcess.stdinEnabled = true;
        actionProcess.command = cmd;
        actionProcess.running = true;
    }

    function toggleWifi() {
        runAction(["nmcli", "radio", "wifi", wifiEnabled ? "off" : "on"]);
    }

    function connectWifi(ssid, password) {
        const cleanSsid = (ssid || "").trim();
        if (cleanSsid.length === 0) {
            return;
        }
        const savedFlag = savedWifiNames[cleanSsid] ? "1" : "0";
        const pwdPayload = (password && password.length > 0) ? (password + "\n") : "";
        runAction([root.helperPath, "wifi-connect", savedFlag, "--", cleanSsid], pwdPayload);
    }

    function disconnectActive() {
        if (activeName.length > 0) {
            runAction(["nmcli", "connection", "down", "id", activeName]);
        } else if (activeDevice.length > 0) {
            runAction(["nmcli", "device", "disconnect", activeDevice]);
        }
    }

    function forgetNetwork(name) {
        const cleanName = (name || "").trim();
        if (cleanName.length === 0) {
            return;
        }
        // No "--" here: nmcli reads it as a connection name. Values after "id" are never parsed as options.
        runAction(["nmcli", "connection", "delete", "id", cleanName]);
    }

    Component.onCompleted: {
        refreshStatus();
    }
}
