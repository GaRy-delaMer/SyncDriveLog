import QtQuick 2.6

QtObject {
    id: theme

    property string themeId: "ford_night"
    property string accentHex: "#2E9BFF"
    property int tileOpacityPct: 75
    property string bgMode: "transparent"
    property string bgCustomPath: ""

    readonly property var accentPalette: [
        "#2E9BFF",
        "#00D2FF",
        "#E53935",
        "#F3B02C",
        "#2ECC71",
        "#FFFFFF"
    ]

    readonly property bool isLight: themeId === "day_light"

    readonly property string bgGradTop: {
        if (themeId === "sport_st")  return "#0A0C10";
        if (themeId === "amber_gt")  return "#120E09";
        if (themeId === "day_light") return "#E6ECF4";
        return "#070F1C";
    }
    readonly property string bgGradBot: {
        if (themeId === "sport_st")  return "#1A0D10";
        if (themeId === "amber_gt")  return "#1F160B";
        if (themeId === "day_light") return "#CFD9E6";
        return "#10223C";
    }

    readonly property string sidebarBaseHex: {
        if (themeId === "sport_st")  return "#0E1016";
        if (themeId === "amber_gt")  return "#17110B";
        if (themeId === "day_light") return "#DCE4EF";
        return "#0A1628";
    }
    readonly property string tileBaseHex: {
        if (themeId === "sport_st")  return "#171920";
        if (themeId === "amber_gt")  return "#221910";
        if (themeId === "day_light") return "#FFFFFF";
        return "#122138";
    }

    readonly property color textPrimary: isLight ? "#121C2B" : "#F2F6FC"
    readonly property color textMuted:   isLight ? "#4E6078" : "#9BB0C9"
    readonly property color borderColor: isLight ? "#B5C5D8" : "#2D476B"

    readonly property color okColor:     "#2ECC71"
    readonly property color warnColor:   "#F39C12"
    readonly property color dangerColor: "#E74C3C"
    readonly property color accentColor: accentHex

    readonly property real tileAlpha: Math.max(0.0, Math.min(1.0, tileOpacityPct / 100.0))
    readonly property color tileColor: hexToRgba(tileBaseHex, tileAlpha)
    readonly property color tileStrongColor: hexToRgba(tileBaseHex, Math.min(1.0, tileAlpha + 0.15))
    readonly property color sidebarColor: hexToRgba(sidebarBaseHex, Math.max(0.55, tileAlpha))

    function hexToRgba(hex, alpha) {
        if (!hex || hex.length < 7) return Qt.rgba(0.07, 0.13, 0.22, alpha);
        var r = parseInt(hex.substr(1, 2), 16) / 255.0;
        var g = parseInt(hex.substr(3, 2), 16) / 255.0;
        var b = parseInt(hex.substr(5, 2), 16) / 255.0;
        return Qt.rgba(r, g, b, alpha);
    }

    function applyFromSettings(s) {
        if (!s) return;
        if (s.theme_id) themeId = s.theme_id;
        if (s.accent_color) accentHex = s.accent_color;
        if (s.tile_opacity !== undefined && s.tile_opacity !== "") {
            var op = parseInt(s.tile_opacity, 10);
            if (!isNaN(op)) tileOpacityPct = op;
        }
        if (s.bg_mode) bgMode = s.bg_mode;
        if (s.bg_custom_path !== undefined) bgCustomPath = s.bg_custom_path;
    }
}
