import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: wallpaperLayer

    property var modelData: null
    property string source: ""

    screen: modelData
    visible: source.length > 0

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WallpaperTransition {
        anchors.fill: parent
        source: wallpaperLayer.source
        duration: 1000
    }
}
