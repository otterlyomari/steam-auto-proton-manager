import QtQuick
import QtQuick.Controls

Button {
    id: control

    required property var theme
    property string variant: "secondary" // "secondary" | "primary" | "danger"

    implicitWidth: 88
    implicitHeight: 32
    leftPadding: 14
    rightPadding: 14
    hoverEnabled: true

    readonly property color baseAlt: theme && theme.pal ? Qt.color(theme.pal.surfaceAlt) : Qt.rgba(0.2, 0.22, 0.25, 1)
    readonly property color accentColor: theme && theme.pal ? theme.pal.accent : "#38bdf8"
    readonly property color accentTextColor: theme && theme.pal ? theme.pal.accentText : "#ffffff"
    readonly property color textColor: theme && theme.pal ? theme.pal.text : "#f1f5f9"
    readonly property color hairlineColor: theme && theme.pal ? theme.pal.hairline : "#475569"

    background: Rectangle {
        radius: 8
        border.width: 1
        border.color: {
            if (!control.enabled) return hairlineColor
            if (control.variant === "danger") return control.hovered ? "#f87171" : Qt.rgba(0.94, 0.35, 0.35, 0.75)
            return (control.hovered || control.down) ? accentColor : hairlineColor
        }
        color: {
            if (!control.enabled) return Qt.rgba(baseAlt.r, baseAlt.g, baseAlt.b, 0.35)
            if (control.variant === "danger") {
                if (control.down) return "#dc2626"
                if (control.hovered) return Qt.rgba(0.86, 0.22, 0.22, 0.35)
                return Qt.rgba(baseAlt.r, baseAlt.g, baseAlt.b, 0.72)
            }
            if (control.variant === "primary") {
                if (control.down) return Qt.darker(accentColor, 1.15)
                if (control.hovered) return Qt.lighter(accentColor, 1.08)
                return Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.28)
            }
            if (control.down) return accentColor
            if (control.hovered) return baseAlt
            return Qt.rgba(baseAlt.r, baseAlt.g, baseAlt.b, 0.72)
        }
    }

    contentItem: Text {
        text: control.text
        color: {
            if (!control.enabled) return theme && theme.pal ? theme.pal.muted : "#94a3b8"
            if (control.variant === "secondary" && control.down) return accentTextColor
            if (control.variant === "primary" && (control.down || control.hovered)) return accentTextColor
            if (control.variant === "danger" && control.down) return "#ffffff"
            return textColor
        }
        font.family: theme ? theme.fontFamily : ""
        font.bold: true
        font.pixelSize: theme ? theme.fontSize : 13
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}