pragma Singleton
import QtQuick

QtObject {
    id: colors

    // ─── Raw Palette Hex Values (Catppuccin Mocha fallbacks) ────────────────
    property string rawBg:           "#181825"
    property string rawSurface:      "#1e1e2e"
    property string rawSurfaceHigh:  "#313244"
    property string rawOnSurface:    "#cdd6f4"
    property string rawOnSurfaceVar: "#a6adc8"
    property string rawOutline:      "#6c7086"
    property string rawPrimary:      "#89b4fa"
    property string rawSecondary:    "#cba6f7"
    property string rawTertiary:     "#94e2d5"
    property string rawError:        "#f38ba8"
    property string rawWarning:      "#f9e2af"
    property string rawPeach:        "#fab387"
    property string rawGreen:        "#a6e3a1"
    property bool isDark:            true

    // ─── Glassmorphic Opacity Hex Prefixes ──────────────────────────────────
    property string alphaBase:       "80"   // ~50%
    property string alphaElevated:   "d9"   // ~85%
    property string alphaPill:       "59"   // ~35%
    property string alphaHover:      "80"   // ~50%
    property string alphaHoverSoft:  "66"   // ~40%
    property string alphaBorder:      "33"   // ~20%
    property string alphaBorderSoft:  "22"   // ~13%
    property string alphaBorderOuter: "cc"   // ~80% outer accent border

    function withAlpha(alphaHex, hexColor) {
        if (!hexColor || hexColor.length < 7) return "#4d181825";
        return "#" + alphaHex + hexColor.substring(1);
    }

    // ─── Semantic UI Tokens ─────────────────────────────────────────────────
    readonly property color bgBase:          withAlpha(alphaBase, rawBg)
    readonly property color bgElevated:      withAlpha(alphaElevated, rawBg)
    readonly property color bgPill:          withAlpha(alphaPill, rawSurface)
    readonly property color bgHover:         withAlpha(alphaHover, rawSurfaceHigh)
    readonly property color bgHoverSoft:     withAlpha(alphaHoverSoft, rawSurfaceHigh)
    readonly property color bgTrack:         rawSurfaceHigh
    readonly property color border:          withAlpha(alphaBorder, rawOnSurface)
    readonly property color borderSoft:      withAlpha(alphaBorderSoft, rawOnSurface)
    readonly property color borderOuter:     withAlpha(alphaBorderOuter, rawPrimary)

    function relativeLuminance(c) {
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
    }

    readonly property color textPrimary:     isDark ? rawOnSurface : "#11111b"
    readonly property color textBody:        isDark ? rawOnSurface : "#1e1e2e"
    readonly property color textSecondary:   isDark ? rawOnSurfaceVar : "#3b3e52"
    readonly property color textMuted:       isDark ? rawOutline : "#5c5f77"
    readonly property color textOnAccent:    relativeLuminance(accent) > 0.42 ? "#11111b" : "#f8fafc"

    readonly property color accent:          rawPrimary
    readonly property color accentSecondary: rawSecondary
    readonly property color accentTertiary:  rawTertiary
    readonly property color accentGreen:     rawGreen
    readonly property color accentYellow:    rawWarning
    readonly property color accentPeach:     rawPeach
    readonly property color accentRed:       rawError
}
