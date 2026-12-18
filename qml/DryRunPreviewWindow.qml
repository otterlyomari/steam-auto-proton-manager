import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: dryRunWindow
    title: "Dry-Run Preview"
    width: 1080
    height: 440
    minimumWidth: 520
    minimumHeight: 260
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint

    required property var controller
    required property var theme
    property string previewText: ""

    readonly property var parsedRows: buildRows(previewText)

    function cleanField(str) {
        return str.replace(/[\r\n\t]+/g, " ").trim()
    }

    function extractQuoted(line, key) {
        var token = key + "="
        var idx = line.indexOf(token)
        if (idx === -1) return ""
        var rest = line.slice(idx + token.length)
        if (rest.startsWith("\"")) {
            var end = rest.indexOf("\"", 1)
            return end !== -1 ? rest.slice(1, end) : rest.slice(1)
        }
        var space = rest.indexOf(" ")
        return space !== -1 ? rest.slice(0, space) : rest
    }

    function matchesConfiguredSkip(name, appId, ctrl) {
        if (!ctrl) return false
        var lowerName = (name || "").toLowerCase()
        var idStr = String(appId || "").trim()

        var appIds = String(ctrl.skipAppids || "")
            .split(",")
            .map(function(s) { return s.trim() })
            .filter(function(s) { return s.length > 0 })
        if (idStr.length > 0 && appIds.indexOf(idStr) !== -1) return true

        var keywords = String(ctrl.skipKeywords || "")
            .split(",")
            .map(function(s) { return s.toLowerCase().trim() })
            .filter(function(s) { return s.length > 0 })
        for (var i = 0; i < keywords.length; i++) {
            if (lowerName.indexOf(keywords[i]) !== -1) return true
        }
        return false
    }

    function isTruncatedOrphan(line) {
        var hasTag = /\[(SET|KEEP|SKIP|ERR|INFO|WOULD SET)\]/.test(line)
        var hasKv = /\b(app_id|name|reason|tool|phase)=/.test(line)
        if (hasTag || hasKv) return false
        return /^"?[a-z][a-z0-9 ':-]*"?$/.test(line) && line.indexOf(" ") !== -1
    }

    function buildRows(raw) {
        if (!raw || raw.length === 0) return []
        var lines = raw.split(/\r?\n/)
        var rows = []

        for (var i = 0; i < lines.length; i++) {
            var line = cleanField(lines[i])
            if (line.length === 0 || isTruncatedOrphan(line)) continue

            if (line.indexOf("[WOULD SET]") === 0) {
                rows.push({
                    kind: "INFO",
                    name: "Summary",
                    reason: line.replace("[WOULD SET]", "").trim()
                })
                continue
            }

            var kind = line.indexOf("[SET]") !== -1 ? "SET"
                     : line.indexOf("[KEEP]") !== -1 ? "KEEP"
                     : line.indexOf("[SKIP]") !== -1 ? "SKIP"
                     : (line.indexOf("[ERR]") !== -1 || line.indexOf("ERR") !== -1) ? "ERR"
                     : "INFO"

            var appId = extractQuoted(line, "app_id")
            var name = extractQuoted(line, "name")
            var reason = extractQuoted(line, "reason")
            var tool = extractQuoted(line, "tool")

            if (name.length === 0) {
                name = line.replace(/^\[(SET|KEEP|SKIP|ERR|INFO)\]\s*/, "")
            }

            if (kind !== "ERR" && matchesConfiguredSkip(name, appId, dryRunWindow.controller)) {
                kind = "SKIP"
                if (reason.length === 0) reason = "excluded by rules"
            }

            if (reason.length === 0) {
                if (kind === "KEEP") reason = "already mapped"
                else if (kind === "SET") reason = tool ? ("map to " + tool) : "unmapped"
                else if (kind === "SKIP") reason = "filtered out"
                else reason = ""
            }

            rows.push({ kind: kind, name: name, reason: reason })
        }
        return rows
    }

    function frostedRowBg(kind) {
        if (dryRunWindow.controller.highContrast) return dryRunWindow.theme.pal.surface
        var base = Qt.color(dryRunWindow.theme.pal.surfaceAlt)
        var alpha = dryRunWindow.theme.darkMode ? 0.56 : 0.68
        if (kind === "SET") {
            var s = Qt.color(dryRunWindow.theme.pal.railSet)
            return Qt.rgba(
                base.r * 0.85 + s.r * 0.15,
                base.g * 0.85 + s.g * 0.15,
                base.b * 0.85 + s.b * 0.15,
                alpha
            )
        }
        return Qt.rgba(base.r, base.g, base.b, alpha)
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        clip: true
        border.color: dryRunWindow.theme.pal.hairline
        border.width: dryRunWindow.controller.highContrast ? 2 : 1

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.rgba(
                    Qt.color(dryRunWindow.theme.pal.glassElevated).r,
                    Qt.color(dryRunWindow.theme.pal.glassElevated).g,
                    Qt.color(dryRunWindow.theme.pal.glassElevated).b,
                    dryRunWindow.controller.highContrast ? 0.98 : 0.90
                )
            }
            GradientStop {
                position: 1.0
                color: Qt.rgba(
                    Qt.color(dryRunWindow.theme.pal.glassSurface).r,
                    Qt.color(dryRunWindow.theme.pal.glassSurface).g,
                    Qt.color(dryRunWindow.theme.pal.glassSurface).b,
                    dryRunWindow.controller.highContrast ? 0.98 : 0.82
                )
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 1
            color: dryRunWindow.theme.pal.bevelTop
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Draggable header bar
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 48
                color: Qt.rgba(
                    Qt.color(dryRunWindow.theme.pal.glassElevated).r,
                    Qt.color(dryRunWindow.theme.pal.glassElevated).g,
                    Qt.color(dryRunWindow.theme.pal.glassElevated).b,
                    0.94
                )

                MouseArea {
                    anchors.fill: parent
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: function(mouse) {
                        if (mouse.button === Qt.LeftButton) {
                            dryRunWindow.startSystemMove()
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: dryRunWindow.theme.pal.hairline
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 14

                    Label {
                        text: dryRunWindow.title
                        color: dryRunWindow.theme.pal.text
                        font.family: dryRunWindow.theme.fontFamily
                        font.bold: true
                        font.pixelSize: dryRunWindow.theme.fontSize + 3
                    }

                    Label {
                        text: "drag anywhere"
                        color: dryRunWindow.theme.pal.muted
                        font.family: dryRunWindow.theme.fontFamily
                        font.pixelSize: dryRunWindow.theme.fontSize - 2
                        opacity: 0.75
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        radius: 999
                        color: dryRunWindow.theme.pal.surfaceAlt
                        border.color: dryRunWindow.theme.pal.hairline
                        border.width: 1
                        implicitWidth: countLabel.implicitWidth + 16
                        implicitHeight: 24

                        Label {
                            id: countLabel
                            anchors.centerIn: parent
                            text: dryRunWindow.parsedRows.length + " items"
                            color: dryRunWindow.theme.pal.muted
                            font.family: dryRunWindow.theme.fontFamily
                            font.pixelSize: dryRunWindow.theme.fontSize - 1
                        }
                    }
                }
            }

            // Scrollable preview rows
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: previewList
                    anchors.fill: parent
                    anchors.topMargin: 10
                    anchors.bottomMargin: 10
                    anchors.leftMargin: 14
                    anchors.rightMargin: 20
                    model: dryRunWindow.parsedRows
                    spacing: dryRunWindow.controller.compactRows ? 4 : 6
                    boundsBehavior: Flickable.StopAtBounds
                    flickDeceleration: 2400

                    property bool userScrolling: false

                    Timer {
                        id: scrollFadeTimer
                        interval: 550
                        repeat: false
                        onTriggered: previewList.userScrolling = false
                    }

                    onFlickStarted: { userScrolling = true; scrollFadeTimer.stop() }
                    onFlickEnded: scrollFadeTimer.restart()
                    onMovementStarted: { userScrolling = true; scrollFadeTimer.stop() }
                    onMovementEnded: scrollFadeTimer.restart()

                    ScrollBar.vertical: ScrollBar {
                        id: vBar
                        policy: previewList.contentHeight > previewList.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                        hoverEnabled: true

                        readonly property bool showBar: hovered || pressed || railHover.hovered || previewList.userScrolling

                        opacity: showBar ? 0.85 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }

                        HoverHandler { id: railHover; target: vBar; margin: 18 }

                        contentItem: Rectangle {
                            implicitWidth: (vBar.hovered || vBar.pressed || railHover.hovered) ? 8 : 5
                            radius: width / 2
                            color: vBar.pressed ? dryRunWindow.theme.pal.accent
                                 : (vBar.hovered || railHover.hovered) ? dryRunWindow.theme.pal.text
                                 : dryRunWindow.theme.pal.muted
                            Behavior on implicitWidth { NumberAnimation { duration: 150 } }
                        }
                    }

                    delegate: Rectangle {
                        required property var modelData
                        readonly property color rail: dryRunWindow.theme.railColor(modelData.kind)

                        width: previewList.width - 6
                        height: dryRunWindow.controller.compactRows
                            ? 34
                            : (dryRunWindow.controller.dyslexiaFriendly ? 48 : 42)
                        radius: 9
                        color: dryRunWindow.frostedRowBg(modelData.kind)
                        border.color: dryRunWindow.theme.pal.hairline
                        border.width: dryRunWindow.controller.highContrast ? 2 : 1
                        clip: true

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 3
                            height: 1
                            color: dryRunWindow.theme.pal.bevelTop
                            opacity: 0.55
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 3
                            color: rail
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                radius: 6
                                color: dryRunWindow.theme.badgeBg(modelData.kind)
                                border.color: Qt.rgba(rail.r, rail.g, rail.b, 0.35)
                                border.width: 1
                                Layout.preferredWidth: 58
                                Layout.preferredHeight: 22

                                Label {
                                    anchors.centerIn: parent
                                    text: modelData.kind
                                    color: rail
                                    font.family: dryRunWindow.theme.fontFamily
                                    font.bold: true
                                    font.pixelSize: dryRunWindow.theme.fontSize - 1
                                }
                            }

                            Label {
                                text: modelData.name
                                color: dryRunWindow.theme.pal.text
                                font.family: dryRunWindow.theme.fontFamily
                                font.bold: modelData.kind === "SET"
                                font.pixelSize: dryRunWindow.theme.fontSize + 1
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Label {
                                text: modelData.reason
                                color: dryRunWindow.theme.pal.muted
                                font.family: dryRunWindow.theme.fontFamily
                                font.pixelSize: dryRunWindow.theme.fontSize
                                font.wordSpacing: dryRunWindow.controller.dyslexiaFriendly ? 4 : 0
                                wrapMode: Text.NoWrap
                            }
                        }
                    }
                }
            }

            // Footer
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 54
                color: Qt.rgba(
                    Qt.color(dryRunWindow.theme.pal.glassElevated).r,
                    Qt.color(dryRunWindow.theme.pal.glassElevated).g,
                    Qt.color(dryRunWindow.theme.pal.glassElevated).b,
                    0.92
                )

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: dryRunWindow.theme.pal.hairline
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.rightMargin: 14

                    Item { Layout.fillWidth: true }

                    Button {
                        id: okBtn
                        text: "OK"
                        implicitWidth: 88
                        implicitHeight: 32
                        hoverEnabled: true

                        background: Rectangle {
                            radius: 8
                            color: okBtn.down ? dryRunWindow.theme.pal.accent
                                 : okBtn.hovered ? dryRunWindow.theme.pal.surfaceAlt
                                 : Qt.rgba(
                                       Qt.color(dryRunWindow.theme.pal.surfaceAlt).r,
                                       Qt.color(dryRunWindow.theme.pal.surfaceAlt).g,
                                       Qt.color(dryRunWindow.theme.pal.surfaceAlt).b,
                                       0.72
                                   )
                            border.color: okBtn.hovered ? dryRunWindow.theme.pal.accent : dryRunWindow.theme.pal.hairline
                            border.width: 1
                        }

                        contentItem: Text {
                            text: okBtn.text
                            color: okBtn.down ? dryRunWindow.theme.pal.accentText : dryRunWindow.theme.pal.text
                            font.family: dryRunWindow.theme.fontFamily
                            font.bold: true
                            font.pixelSize: dryRunWindow.theme.fontSize
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        onClicked: dryRunWindow.close()
                    }
                }
            }
        }
    }
}