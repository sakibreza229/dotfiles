import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../../daemon/hyprland"
import "../../daemon/theme"

Rectangle {
    id: activeAppWidget

    readonly property string activeAppClass: HyprlandDaemon.activeAppClass
    readonly property string resolvedIcon: getAppIcon(activeAppClass)

    function resolveIconPath(iconName) {
        if (!iconName || iconName.length === 0) return "";
        if (iconName.startsWith("/") || iconName.startsWith("file://") || iconName.startsWith("image://")) {
            return iconName;
        }
        var p = Quickshell.iconPath(iconName, true);
        return p || "";
    }

    function getAppIcon(appClass) {
        if (!appClass || appClass.length === 0) return "";
        var lower = appClass.toLowerCase();

        // 1. Check DesktopEntries for exact desktop file / startupClass match
        if (typeof DesktopEntries !== "undefined") {
            var byId = DesktopEntries.byId(appClass) || DesktopEntries.byId(lower);
            if (byId && byId.icon) {
                var idIcon = resolveIconPath(byId.icon);
                if (idIcon.length > 0) return idIcon;
            }
            if (DesktopEntries.applications) {
                var apps = DesktopEntries.applications.values;
                for (var i = 0; i < apps.length; i++) {
                    var app = apps[i];
                    if (!app || !app.icon) continue;
                    var appId = (app.id || "").toLowerCase();
                    var wmClass = (app.startupClass || "").toLowerCase();
                    if (appId === lower || wmClass === lower) {
                        var found = resolveIconPath(app.icon);
                        if (found.length > 0) return found;
                    }
                }
            }
        }

        var iconMap = {
            "code-oss": "com.visualstudio.code.oss",
            "code": "com.visualstudio.code.oss",
            "vscode": "com.visualstudio.code",
            "spotify": "spotify-client",
            "antigravity-ide": "antigravity-ide"
        };

        if (iconMap[lower]) {
            var mapped = Quickshell.iconPath(iconMap[lower], true);
            if (mapped) return mapped;
        }

        var path = Quickshell.iconPath(lower, true);
        if (path) return path;

        if (lower !== appClass) {
            path = Quickshell.iconPath(appClass, true);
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
    color: ThemeDaemon.bgPill

    RowLayout {
        id: appRow
        anchors.centerIn: parent
        spacing: 6

        Item {
            id: appIconBox
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            visible: activeAppWidget.resolvedIcon.length > 0

            IconImage {
                anchors.fill: parent
                width: 16
                height: 16
                source: activeAppWidget.resolvedIcon
            }
        }

        Text {
            text: "󱂬"
            color: ThemeDaemon.accentSecondary
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 12
            visible: !appIconBox.visible
        }

        Text {
            text: activeAppWidget.activeAppClass.length > 0 ? activeAppWidget.getAppName(activeAppWidget.activeAppClass) : "Desktop"
            color: activeAppWidget.activeAppClass.length > 0 ? ThemeDaemon.textPrimary : "#e2e8f0"
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }
}
