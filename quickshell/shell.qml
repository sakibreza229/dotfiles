import QtQuick
import Quickshell
import Quickshell.Io
import "daemon/wallpaper"
import "statusbar"
import "launcher"
import "wallpaper"

ShellRoot {
    id: root

    IpcHandler {
        target: "launcher"
        function toggle(): void { appLauncher.toggle(); }
        function open(): void { appLauncher.open(); }
        function close(): void { appLauncher.close(); }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { wallpaperPicker.toggle(); }
        function open(): void { wallpaperPicker.open(); }
        function close(): void { wallpaperPicker.close(); }
        function next(): void { wallpaperPicker.nextWallpaper(); }
    }

    AppLauncher {
        id: appLauncher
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

