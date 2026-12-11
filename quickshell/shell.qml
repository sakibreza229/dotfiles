//@ pragma UseQApplication
//@ pragma IconTheme Colloid-Wal-Dark
//@ pragma DefaultEnv QT_QPA_PLATFORMTHEME=gtk3
import QtQuick
import Quickshell
import Quickshell.Io
import "daemon/wallpaper"
import "daemon/theme"
import "daemon/connectivity"
import "daemon/system"
import "statusbar"
import "statusbar/widgets"
import "panel"
import "screenshot"
import "launcher"
import "wallpaper"
import "tools"
import "polkit"
import "cursortrail"

ShellRoot {
    id: root

    PolkitDialog {}
    OsdPopup {}
    ShotOverlay {}
    ShotTextPanel {}

    // Ensure ThemeDaemon and ClipboardTool initialize on startup
    readonly property color _themeAccent: ThemeDaemon.accent
    readonly property int _clipboardInit: ClipboardTool.history.length

    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle(); }
        function open(): void { launcher.open(); }
        function close(): void { launcher.close(); }
    }

    IpcHandler {
        target: "screenshot"
        function region(): void { ScreenshotTool.captureRegion(); }
        function full(): void { ScreenshotTool.captureFull(); }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { wallpaperPicker.toggle(); }
        function open(): void { wallpaperPicker.open(); }
        function close(): void { wallpaperPicker.close(); }
        function next(): void { wallpaperPicker.nextWallpaper(); }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { ClipboardTool.toggle(); }
        function open(): void { ClipboardTool.open(); }
        function close(): void { ClipboardTool.close(); }
    }

    IpcHandler {
        target: "emoji"
        function toggle(): void { EmojiTool.toggle(); }
        function open(): void { EmojiTool.open(); }
        function close(): void { EmojiTool.close(); }
    }

    IpcHandler {
        target: "theme"
        function toggle(): void { themePicker.toggle(); }
        function open(): void { themePicker.open(); }
        function close(): void { themePicker.close(); }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { settingsPanel.toggle(); }
        function open(): void { settingsPanel.open(); }
        function close(): void { settingsPanel.close(); }
    }

    IpcHandler {
        target: "cursortrail"
        function toggle(): void { CursorTrailDaemon.toggle(); }
        function enable(): void { CursorTrailDaemon.enable(); }
        function disable(): void { CursorTrailDaemon.disable(); }
    }

    Launcher {
        id: launcher
        onCommandTriggered: commandId => {
            if (commandId === "wallpaper") {
                wallpaperPicker.open();
            } else if (commandId === "theme") {
                themePicker.open();
            } else if (commandId === "darkmode") {
                ThemeDaemon.toggleDarkMode();
            } else if (commandId === "clipboard") {
                ClipboardTool.open();
            } else if (commandId === "screenshot") {
                ScreenshotTool.captureRegion();
            } else if (commandId === "wifi") {
                WifiDaemon.toggle();
            } else if (commandId === "bluetooth") {
                BluetoothDaemon.toggle();
            } else if (commandId === "mute") {
                VolumeDaemon.toggleMute();
            } else if (commandId === "settings") {
                settingsPanel.open();
            } else if (commandId === "cursortrail") {
                CursorTrailDaemon.toggle();
            } else if (commandId === "reload") {
                Quickshell.execDetached(["sh", "-c", "pkill -x pactl || true; pkill -x quickshell || true; sleep 0.3; setsid -f quickshell -d >/dev/null 2>&1 </dev/null"]);
            }
        }
    }

    WallpaperPicker {
        id: wallpaperPicker
    }

    ThemePicker {
        id: themePicker
    }

    SettingsPanel {
        id: settingsPanel
    }

    Variants {
        model: Quickshell.screens
        delegate: WallpaperLayer {
            required property var modelData
            screen: modelData
            source: WallpaperDaemon.currentWallpaper.length > 0 ? ("file://" + WallpaperDaemon.currentWallpaper) : ""
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: StatusBar {
            required property var modelData
            screen: modelData
            onLauncherRequested: appLauncher.toggle()
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: CursorTrailOverlay {
            required property var modelData
            screen: modelData
        }
    }
}

