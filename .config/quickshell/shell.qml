//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Adjust this to make the shell smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import "./Modules/Common/"
import "./Modules/AppImageInstaller/"
import "./Modules/BackgroundWidgets/"
import "./Modules/Bar/"
import "./Modules/Cheatsheet/"
import "./Modules/ClickVisualizer/"
import "./Modules/Dock/"
import "./Modules/MediaControls/"
import "./Modules/NotificationPopup/"
import "./Modules/OnScreenDisplay/"
import "./Modules/OnScreenKeyboard/"
import "./Modules/Overview/"
import "./Modules/ReloadPopup/"
import "./Modules/ScreenCorners/"
import "./Modules/Session/"
import "./Modules/SidebarLeft/"
import "./Modules/SidebarRight/"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "./Services/"

// Enable or disable modules here. 
ShellRoot {
    id: root

    property bool enableBar: ConfigOptions.bar.enable
    property bool enableBackgroundWidgets: true
    property bool enableCheatsheet: true
    property bool enableClickVisualizer: true
    property bool enableDock: ConfigOptions.dock.enable
    property bool enableMediaControls: true
    property bool enableNotificationPopup: true
    property bool enableOnScreenDisplayBrightness: true
    property bool enableOnScreenDisplayVolume: true
    property bool enableOnScreenKeyboard: true
    property bool enableOverview: true
    property bool enableReloadPopup: true
    property bool enableScreenCorners: true
    property bool enableSession: true
    property bool enableSidebarLeft: true
    property bool enableSidebarRight: true

    IpcHandler {
        target: "carbon"

        function ping(): void {}
        function setScreenLocked(locked: bool): void {
            GlobalStates.screenLocked = locked
        }
    }

    function initializeNightLight(): void {
        if (PersistentStateManager.allowWriteback)
            void NightLight.enabled
    }

    Component.onDestruction: {
        ScreenClip.cancel()
        ScreenPins.clear()
    }

    // Force initialization of some singletons
    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        ConfigLoader.loadConfig()
        PersistentStateManager.loadStates()
        initializeNightLight()
        Idle.inhibit
        // Instantiate capture owners before reload transfers their temporary-resource lists.
        void ScreenClip.busy
        void ScreenPins.owned
        Cliphist.refresh()
        FirstRunExperience.load()
    }

    Connections {
        target: PersistentStateManager
        function onAllowWritebackChanged(): void { root.initializeNightLight() }
    }

    Autolock {
        timeout: ConfigOptions.autolock.timeout
    }

    Recorder {}

    LazyLoader { active: root.enableBar; component: Bar {} }
    LazyLoader {
        active: !root.enableBar
            || (!ConfigOptions.bar.modules.showLeftSidebarButton
                && !ConfigOptions.bar.modules.showRightSidebarButton)
        component: BarSettingsRecovery {}
    }
    LazyLoader { active: root.enableBackgroundWidgets && ConfigOptions.background.showClock; component: BackgroundWidgets {} }
    LazyLoader { active: root.enableCheatsheet; component: Cheatsheet {} }
    LazyLoader { active: root.enableClickVisualizer && ConfigOptions.accessibility.showMouseClicks; component: ClickVisualizer {} }
    LazyLoader { active: root.enableDock; component: Dock {} }
    LazyLoader { active: root.enableMediaControls; component: MediaControls {} }
    LazyLoader { active: root.enableNotificationPopup; component: NotificationPopup {} }
    LazyLoader { active: root.enableOnScreenDisplayBrightness; component: OnScreenDisplayBrightness {} }
    LazyLoader { active: root.enableOnScreenDisplayVolume; component: OnScreenDisplayVolume {} }
    LazyLoader { active: root.enableOnScreenKeyboard; component: OnScreenKeyboard {} }
    LazyLoader { active: root.enableOverview; component: Overview {} }
    LazyLoader { active: root.enableReloadPopup; component: ReloadPopup {} }
    LazyLoader { active: root.enableScreenCorners; component: ScreenCorners {} }
    LazyLoader { active: root.enableSession; component: Session {} }
    LazyLoader { active: root.enableSidebarLeft; component: SidebarLeft {} }
    LazyLoader { active: root.enableSidebarRight; component: SidebarRight {} }

    AppImageInstaller {}
}
