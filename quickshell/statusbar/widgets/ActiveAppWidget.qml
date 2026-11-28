import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Rectangle {
    id: activeAppWidget

    required property string activeAppClass

    function getAppIcon(appClass) {
        if (!appClass || appClass.length === 0) return "";
        var lower = appClass.toLowerCase();

        var iconMap = {
            "code-oss": "com.visualstudio.code.oss",
            "code": "com.visualstudio.code.oss",
            "vscode": "com.visualstudio.code",
            "spotify": "spotify-client",
            "antigravity-ide": "antigravity-ide"
        };

        if (iconMap[lower]) {
            var mapped = Quickshell.iconPath(iconMap[lower]);
            if (mapped) return mapped;
        }

        var path = Quickshell.iconPath(lower);
        if (path) return path;

        if (lower !== appClass) {
            path = Quickshell.iconPath(appClass);
            if (path) return path;
        }

        return "";
    }

    function getAppName(appClass) {
        if (!appClass || appClass.length === 0) return "";
        var lower = appClass.toLowerCase();

        var nameMap = {
            "code-oss": "Code",
            "code": "VS Code",
            "vscode": "VS Code",
            "antigravity-ide": "Antigravity",
            "kitty": "Kitty",
            "firefox": "Firefox",
            "google-chrome": "Chrome",
            "chromium": "Chromium",
            "spotify": "Spotify",
            "discord": "Discord",
            "vesktop": "Discord",
            "telegram-desktop": "Telegram",
            "steam": "Steam",
            "thunar": "Thunar",
            "org.kde.dolphin": "Dolphin",
            "dolphin": "Dolphin",
            "nautilus": "Files"
        };

        if (nameMap[lower]) return nameMap[lower];

        if (appClass.indexOf(".") !== -1) {
            var parts = appClass.split(".");
            var last = parts[parts.length - 1];
            if (last.length > 0) return last.charAt(0).toUpperCase() + last.slice(1);
        }

        return appClass.charAt(0).toUpperCase() + appClass.slice(1);
    }

    height: 28
    width: appRow.implicitWidth + 14
    radius: 6
    color: "#4d1e1e2e"

    RowLayout {
        id: appRow
        anchors.centerIn: parent
        spacing: 6

        IconImage {
            id: appIconItem
            width: 16
            height: 16
            source: activeAppWidget.getAppIcon(activeAppWidget.activeAppClass)
            visible: source.length > 0 && status === Image.Ready
        }

        Text {
            text: "󱂬"
            color: "#cba6f7"
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 12
            visible: !appIconItem.visible
        }

        Text {
            text: activeAppWidget.activeAppClass.length > 0 ? activeAppWidget.getAppName(activeAppWidget.activeAppClass) : "Desktop"
            color: activeAppWidget.activeAppClass.length > 0 ? "#ffffff" : "#e2e8f0"
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }
}
