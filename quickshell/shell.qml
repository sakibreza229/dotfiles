import QtQuick
import Quickshell
import "statusbar"
import "launcher"
import "wallpaper"

ShellRoot {
    id: root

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
            source: wallpaperPicker.currentWallpaper.length > 0 ? ("file://" + wallpaperPicker.currentWallpaper) : ""
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: StatusBar {
            required property var modelData
            screen: modelData
            wallpaperSource: wallpaperPicker.currentWallpaper.length > 0 ? ("file://" + wallpaperPicker.currentWallpaper) : ""
            onLauncherRequested: appLauncher.toggle()
        }
    }
}

