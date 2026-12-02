import qs.Modules.Common
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
pragma Singleton
pragma ComponentBehavior: Bound

/**
 * A nice wrapper for default Pipewire audio sink and source.
 */
Singleton {
    id: root

    property bool ready: Pipewire.defaultAudioSink?.ready ?? false
    property PwNode sink: Pipewire.defaultAudioSink
    property PwNode source: Pipewire.defaultAudioSource

    signal sinkProtectionTriggered(string reason);

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    Connections { // Protection against sudden volume changes
        target: root.sink?.audio ?? null
        property bool lastReady: false
        property real lastVolume: 0
        function onVolumeChanged() {
            if (!ConfigOptions.audio.protection.enable) return;
            if (!root.sink || !root.sink.ready || !root.sink.audio) return;

            if (!lastReady) {
                lastVolume = root.sink.audio.volume;
                lastReady = true;
                return;
            }
            const newVolume = root.sink.audio.volume;
            const maxAllowedIncrease = ConfigOptions.audio.protection.maxAllowedIncrease / 100;
            const maxAllowed = ConfigOptions.audio.protection.maxAllowed / 100;

            if (newVolume - lastVolume > maxAllowedIncrease) {
                if (root.sink.ready) {
                    root.sink.audio.volume = lastVolume;
                    root.sinkProtectionTriggered("Illegal increment");
                }
            } else if (newVolume > maxAllowed) {
                root.sinkProtectionTriggered("Exceeded max allowed");
                // Clamp to the limit rather than reverting, so the limit itself is reachable
                if (root.sink.ready) {
                    root.sink.audio.volume = maxAllowed;
                }
            }
            if (root.sink.ready && (isNaN(root.sink.audio.volume) || root.sink.audio.volume === undefined || root.sink.audio.volume === null)) {
                root.sink.audio.volume = 0;
            }
            lastVolume = root.sink.audio.volume;
        }

    }

}
