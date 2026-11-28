//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "daemon/wallpaper"
import "daemon/theme"
import "statusbar"
import "launcher"
import "wallpaper"
import "tools"
import "polkit"

ShellRoot {
    id: root

    PolkitDialog {}

    // Ensure ThemeDaemon initializes on startup
    readonly property color _themeAccent: ThemeDaemon.accent

    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle(); }
        function open(): void { launcher.open(); }
        function close(): void { launcher.close(); }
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

    Launcher {
        id: launcher
        onCommandTriggered: commandId => {
            if (commandId === "wallpaper") {
                wallpaperPicker.open();
            }
        }
    }

    WallpaperPicker {
        id: wallpaperPicker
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
}

