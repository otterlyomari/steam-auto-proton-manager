import QtQuick

QtObject {
    id: theme
    required property var controller

    property bool lightVariant: false
    readonly property bool darkMode: !lightVariant

    readonly property var paletteMap: ({
        "Emerald Frost": {
            bg: "#0c1411", surface: "#14221c", surfaceAlt: "#1b2d25",
            glassSurface: "#cc121d18", glassElevated: "#de1a2922",
            hairline: "#26e8f3ed", bevelTop: "#38e8f3ed",
            border: "#2b493c", text: "#e8f3ed", muted: "#92ada0",
            accent: "#34d399", accentText: "#06140e", danger: "#f87171",
            railSet: "#34d399", railKeep: "#60a5fa", railSkip: "#fbbf24", railErr: "#fb7185", railInfo: "#92ada0"
        },
        "Midnight Slate": {
            bg: "#0b1017", surface: "#151d28", surfaceAlt: "#1d2736",
            glassSurface: "#cc111822", glassElevated: "#de192332",
            hairline: "#26e6eef8", bevelTop: "#38e6eef8",
            border: "#2f4159", text: "#e6eef8", muted: "#8fa4bf",
            accent: "#58a6ff", accentText: "#07111e", danger: "#ff7b72",
            railSet: "#34d399", railKeep: "#58a6ff", railSkip: "#fbbf24", railErr: "#ff7b72", railInfo: "#8fa4bf"
        },
        "Sunset Berry": {
            bg: "#140e18", surface: "#1f1526", surfaceAlt: "#291c32",
            glassSurface: "#cc1a1220", glassElevated: "#de261a30",
            hairline: "#26f6ecfa", bevelTop: "#38f6ecfa",
            border: "#4a325c", text: "#f6ecfa", muted: "#b89ec7",
            accent: "#e879f9", accentText: "#19071d", danger: "#fb7185",
            railSet: "#34d399", railKeep: "#89b4fa", railSkip: "#f9e2af", railErr: "#fb7185", railInfo: "#b89ec7"
        }
    })

    readonly property var lightPaletteMap: ({
        "Emerald Frost": {
            bg: "#edf4f0", surface: "#f7fbf9", surfaceAlt: "#e3eee8",
            glassSurface: "#d9f7fbf9", glassElevated: "#ebffffff",
            hairline: "#220f241b", bevelTop: "#b3ffffff",
            border: "#bdd4c8", text: "#0f241b", muted: "#4d6b5d",
            accent: "#059669", accentText: "#ffffff", danger: "#dc2626",
            railSet: "#059669", railKeep: "#2563eb", railSkip: "#d97706", railErr: "#dc2626", railInfo: "#4d6b5d"
        },
        "Midnight Slate": {
            bg: "#edf2f7", surface: "#f8fafc", surfaceAlt: "#e2e9f2",
            glassSurface: "#d9f8fafc", glassElevated: "#ebffffff",
            hairline: "#220f172a", bevelTop: "#b3ffffff",
            border: "#c4d1e0", text: "#0f172a", muted: "#475569",
            accent: "#0284c7", accentText: "#ffffff", danger: "#dc2626",
            railSet: "#059669", railKeep: "#2563eb", railSkip: "#d97706", railErr: "#dc2626", railInfo: "#475569"
        },
        "Sunset Berry": {
            bg: "#f6eff8", surface: "#fcf9fd", surfaceAlt: "#ede1f2",
            glassSurface: "#d9fcf9fd", glassElevated: "#ebffffff",
            hairline: "#22261233", bevelTop: "#b3ffffff",
            border: "#d5bfe0", text: "#261233", muted: "#6b4c7a",
            accent: "#c026d3", accentText: "#ffffff", danger: "#e11d48",
            railSet: "#059669", railKeep: "#4f46e5", railSkip: "#d97706", railErr: "#e11d48", railInfo: "#6b4c7a"
        }
    })

    readonly property var activeMap: darkMode ? paletteMap : lightPaletteMap
    readonly property var pal: activeMap[controller.themeName] || activeMap["Emerald Frost"]

    readonly property string fontFamily: {
        if (controller.dyslexiaFriendly) return "OpenDyslexic"
        if (controller.fontFamily && controller.fontFamily.length > 0) return controller.fontFamily
        return Qt.application.font.family
    }

    readonly property int fontSize: controller.fontSize + (controller.dyslexiaFriendly ? 1 : 0)

    function railColor(kind) {
        if (kind === "SET")  return pal.railSet
        if (kind === "KEEP") return pal.railKeep
        if (kind === "SKIP") return pal.railSkip
        if (kind === "ERR")  return pal.railErr
        return pal.railInfo
    }

    function badgeBg(kind) {
        if (controller.highContrast) return pal.surfaceAlt
        var c = Qt.color(railColor(kind))
        return Qt.rgba(c.r, c.g, c.b, darkMode ? 0.16 : 0.13)
    }

    function glass(colorVal, alpha) {
        var c = Qt.color(colorVal)
        return Qt.rgba(c.r, c.g, c.b, alpha)
    }
}