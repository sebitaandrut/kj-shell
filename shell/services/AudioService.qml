pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

QtObject {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: Boolean(sink && sink.audio)
    readonly property bool muted: available ? Boolean(sink.audio.muted) : false
    readonly property real volume: available && !isNaN(sink.audio.volume) ? sink.audio.volume : 0
    readonly property int volumePercent: Math.round(Math.max(0, Math.min(1.5, volume)) * 100)
    readonly property string sinkName: sink ? (sink.description || sink.nickname || sink.name || "") : ""

    property bool osdVisible: false

    // On-demand PipeWire mixer state (ref-counted; strictly active while SoundTab or Quick Settings Audio is open)
    property int _mixerWatchCount: 0
    readonly property bool mixerWatched: _mixerWatchCount > 0
    property var outputSinks: []
    property var appStreams: []

    function acquireMixerWatch() {
        _mixerWatchCount += 1;
    }

    function releaseMixerWatch() {
        _mixerWatchCount = Math.max(0, _mixerWatchCount - 1);
    }

    readonly property string helperPath: {
        const base = (Quickshell.env("KJ_SCRIPTS_DIR") || "").trim()
            || ((Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/kj-shell/scripts");
        return base + "/kj-settings-helper";
    }

    property PwObjectTracker sinkTracker: PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    // ========================================================================
    // Microphone (default PipeWire source). Native Quickshell bindings: event-driven, no Process/Timer.
    // ========================================================================
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micAvailable: Boolean(source && source.audio)
    readonly property bool micMuted: micAvailable ? Boolean(source.audio.muted) : false
    readonly property real micVolume: micAvailable && !isNaN(source.audio.volume) ? source.audio.volume : 0
    readonly property int micVolumePercent: Math.round(Math.max(0, Math.min(1.5, micVolume)) * 100)

    property PwObjectTracker sourceTracker: PwObjectTracker {
        objects: Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : []
    }

    // Hardware/virtual capture devices (no streams, no sinks)
    readonly property var inputSources: {
        const list = (Pipewire.nodes && Pipewire.nodes.values) ? Pipewire.nodes.values : [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const n = list[i];
            if (n && n.audio && !n.isStream && !n.isSink) {
                out.push(n);
            }
        }
        return out;
    }

    // Apps currently recording from a microphone. Peak meters (stream.monitor) and
    // captures of an output's monitor (screen-recording audio) do not count.
    readonly property var micUsers: {
        const list = (Pipewire.nodes && Pipewire.nodes.values) ? Pipewire.nodes.values : [];
        const names = [];
        for (let i = 0; i < list.length; ++i) {
            const n = list[i];
            if (!n || !n.isStream || n.type !== PwNodeType.AudioInStream) {
                continue;
            }
            const p = n.properties || {};
            if (p["stream.monitor"] === "true" || p["stream.capture.sink"] === "true") {
                continue;
            }
            const name = p["application.name"] || n.description || n.name || "";
            if (name.length > 0 && names.indexOf(name) < 0) {
                names.push(name);
            }
        }
        return names;
    }
    readonly property bool micInUse: micUsers.length > 0

    function setDefaultSource(node) {
        if (node) {
            Pipewire.preferredDefaultAudioSource = node;
        }
    }

    function setMicVolume(nextVal) {
        if (!micAvailable) {
            return;
        }
        const clamped = Math.max(0, Math.min(1.0, nextVal));
        if (clamped > 0 && source.audio.muted) {
            source.audio.muted = false;
        }
        source.audio.volume = clamped;
    }

    function toggleMicMute() {
        if (micAvailable) {
            source.audio.muted = !source.audio.muted;
        }
    }

    // Single-shot auto-hide timer (never polls; only runs while OSD is shown)
    property Timer osdHideTimer: Timer {
        interval: 1600
        repeat: false
        onTriggered: root.osdVisible = false
    }

    // Debounce timer for live pactl subscribe events while SoundTab is open
    property Timer mixerDebounceTimer: Timer {
        interval: 140
        repeat: false
        onTriggered: root.refreshMixer()
    }

    property Process mixerStateProc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse((this.text || "").trim() || "{}");
                    if (data.ok) {
                        root.outputSinks = Array.isArray(data.sinks) ? data.sinks : [];
                        root.appStreams = Array.isArray(data.apps) ? data.apps : [];
                    }
                } catch (err) {
                    // Ignore malformed output
                }
            }
        }
    }

    // Event-driven PipeWire-Pulse watcher active strictly while SoundTab is open (0% idle CPU at rest)
    property Process mixerWatcherProc: Process {
        command: ["pactl", "subscribe"]
        running: root.mixerWatched
        stdout: SplitParser {
            onRead: function(line) {
                const s = (line || "").toLowerCase();
                if (s.indexOf("sink") !== -1 || s.indexOf("server") !== -1) {
                    root.mixerDebounceTimer.restart();
                }
            }
        }
    }

    onMixerWatchedChanged: {
        if (mixerWatched) {
            refreshMixer();
        } else {
            mixerDebounceTimer.stop();
        }
    }

    function refreshMixer() {
        if (mixerStateProc.running) {
            return;
        }
        mixerStateProc.command = [root.helperPath, "audio-state"];
        mixerStateProc.running = true;
    }

    function setDefaultSink(sinkName) {
        if (!sinkName || sinkName.length === 0) {
            return;
        }
        Quickshell.execDetached([root.helperPath, "audio-set-default-sink", sinkName]);
        mixerDebounceTimer.restart();
    }

    property string _pendingAppVolId: ""
    property int _pendingAppVolPct: 100
    property Timer appVolDebounceTimer: Timer {
        interval: 65
        repeat: false
        running: false
        onTriggered: {
            if (root._pendingAppVolId.length === 0) {
                return;
            }
            if (appVolProc.running) {
                appVolProc.running = false;
            }
            appVolProc.command = [root.helperPath, "audio-set-app-volume", root._pendingAppVolId, String(root._pendingAppVolPct)];
            appVolProc.running = true;
        }
    }
    property Process appVolProc: Process {}

    function setAppVolume(inputId, percent) {
        const pct = Math.max(0, Math.min(150, Math.round(Number(percent) || 0)));
        root._pendingAppVolId = String(inputId);
        root._pendingAppVolPct = pct;
        appVolDebounceTimer.restart();
    }

    function setAppMute(inputId, muted) {
        Quickshell.execDetached([root.helperPath, "audio-set-app-mute", String(inputId), muted ? "1" : "0"]);
        mixerDebounceTimer.restart();
    }

    function moveAppToSink(inputId, sinkName) {
        if (!sinkName || sinkName.length === 0) {
            return;
        }
        Quickshell.execDetached([root.helperPath, "audio-move-app", String(inputId), sinkName]);
        mixerDebounceTimer.restart();
    }

    function showOsd() {
        osdVisible = true;
        osdHideTimer.restart();
    }

    function setVolume(nextVal, triggerOsd) {
        if (!available) {
            return;
        }
        const clamped = Math.max(0, Math.min(1.0, nextVal));
        if (clamped > 0 && sink.audio.muted) {
            sink.audio.muted = false;
        }
        sink.audio.volume = clamped;
        if (triggerOsd) {
            showOsd();
        }
    }

    function stepVolume(delta) {
        setVolume(volume + delta, true);
    }

    function toggleMute(triggerOsd) {
        if (!available) {
            return;
        }
        sink.audio.muted = !sink.audio.muted;
        if (triggerOsd !== false) {
            showOsd();
        }
    }
}
