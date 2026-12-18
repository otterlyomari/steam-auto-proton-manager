import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: logsTab
    required property var controller
    required property var theme

    signal requestForceRemap()
    signal dryRunRequested(string output)

    // Exposed so Main.qml's refreshTimer can read the active filters
    readonly property int currentLimit: Number(limitBox.currentText || "250")
    readonly property string currentKind: kindBox.currentText || "ALL"
    readonly property string currentQuery: searchField.text

    spacing: 10

    function rgbaWithAlpha(colorVal, alpha) {
        var c = Qt.color(colorVal)
        return Qt.rgba(c.r, c.g, c.b, alpha)
    }

    function logKind(parts) {
        if (!parts || parts.length === 0) return "INFO"
        var k = String(parts[0]).trim().toUpperCase()
        if (k === "SET" || k === "KEEP" || k === "SKIP" || k === "ERR" || k === "INFO") return k
        return "INFO"
    }

    function frostedRowColor(parts, kind) {
        if (logsTab.controller.highContrast && parts.length > 1 && parts[1] !== "transparent") {
            return parts[1]
        }
        var base = logsTab.theme.pal.surfaceAlt
        var alpha = logsTab.theme.darkMode ? 0.56 : 0.70
        if (kind === "ERR") {
            var e = Qt.color(logsTab.theme.pal.railErr)
            var b = Qt.color(base)
            return Qt.rgba(b.r * 0.8 + e.r * 0.2, b.g * 0.8 + e.g * 0.2, b.b * 0.8 + e.b * 0.2, alpha)
        }
        return rgbaWithAlpha(base, alpha)
    }

    // Top status & action dock
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 50
        radius: 11
        color: rgbaWithAlpha(logsTab.theme.pal.glassElevated, 0.90)
        border.color: logsTab.theme.pal.hairline
        border.width: logsTab.controller.highContrast ? 2 : 1

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 1
            color: logsTab.theme.pal.bevelTop
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 10
            spacing: 8

            Rectangle {
                width: 8
                height: 8
                radius: 4
                color: logsTab.controller.statusText.toLowerCase().indexOf("running") !== -1
                    ? logsTab.theme.pal.railSet
                    : logsTab.theme.pal.accent
            }

            Label {
                text: logsTab.controller.statusText
                color: logsTab.theme.pal.text
                font.family: logsTab.theme.fontFamily
                font.bold: true
                font.pixelSize: logsTab.theme.fontSize
                elide: Text.ElideRight
                Layout.fillWidth: true
                Accessible.name: "Watcher status"
            }

            GlassButton {
                theme: logsTab.theme
                variant: "secondary"
                text: "Dry-Run"
                implicitWidth: 96
                implicitHeight: 32
                Accessible.name: "Dry-Run"
                onClicked: {
                    logsTab.controller.dryRun()
                    logsTab.dryRunRequested(logsTab.controller.lastActionOutput)
                }
            }

            GlassButton {
                theme: logsTab.theme
                variant: "primary"
                text: "Trigger Service"
                implicitWidth: 126
                implicitHeight: 32
                Accessible.name: "Trigger Service"
                onClicked: logsTab.controller.triggerServiceNow()
            }

            GlassButton {
                theme: logsTab.theme
                variant: "danger"
                text: "Force Re-Map"
                implicitWidth: 118
                implicitHeight: 32
                Accessible.name: "Force Re-Map"
                onClicked: logsTab.requestForceRemap()
            }

            GlassButton {
                theme: logsTab.theme
                variant: "secondary"
                text: "Refresh"
                implicitWidth: 88
                implicitHeight: 32
                Accessible.name: "Refresh"
                onClicked: logsTab.controller.refreshLogsNow(
                    logsTab.currentLimit, logsTab.currentKind, logsTab.currentQuery
                )
            }
        }
    }

    // Search & filter bar
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 46
        radius: 10
        color: rgbaWithAlpha(logsTab.theme.pal.glassSurface, 0.82)
        border.color: logsTab.theme.pal.hairline
        border.width: logsTab.controller.highContrast ? 2 : 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            TextField {
                id: searchField
                Layout.fillWidth: true
                implicitHeight: 32
                placeholderText: "Search game name, AppID, or Proton build..."
                color: logsTab.theme.pal.text
                placeholderTextColor: logsTab.theme.pal.muted
                font.family: logsTab.theme.fontFamily
                font.pixelSize: logsTab.theme.fontSize
                background: Rectangle {
                    radius: 7
                    color: rgbaWithAlpha(logsTab.theme.pal.surface, 0.72)
                    border.color: searchField.activeFocus ? logsTab.theme.pal.accent : logsTab.theme.pal.hairline
                    border.width: 1
                }
                onTextChanged: logsTab.controller.refreshStatusAndLogs(
                    logsTab.currentLimit, logsTab.currentKind, text
                )
            }

            ComboBox {
                id: kindBox
                implicitWidth: 104
                implicitHeight: 32
                hoverEnabled: true
                font.family: logsTab.theme.fontFamily
                font.pixelSize: logsTab.theme.fontSize
                textRole: "name"
                valueRole: "name"
                model: ListModel {
                    ListElement { name: "ALL" }
                    ListElement { name: "SET" }
                    ListElement { name: "KEEP" }
                    ListElement { name: "SKIP" }
                    ListElement { name: "ERR" }
                    ListElement { name: "INFO" }
                }
                onCurrentTextChanged: logsTab.controller.refreshStatusAndLogs(
                    logsTab.currentLimit, currentText, searchField.text
                )

                contentItem: Text {
                    leftPadding: 10
                    rightPadding: 26
                    text: kindBox.displayText
                    font: kindBox.font
                    color: logsTab.theme.pal.text
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

                indicator: Text {
                    z: 2
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "▾"
                    color: (kindBox.hovered || kindBox.popup.visible)
                        ? logsTab.theme.pal.accent
                        : logsTab.theme.pal.muted
                    font.pixelSize: 12
                }

                background: Rectangle {
                    radius: 7
                    color: logsTab.rgbaWithAlpha(logsTab.theme.pal.surface, 0.78)
                    border.width: 1
                    border.color: (kindBox.activeFocus || kindBox.popup.visible || kindBox.hovered)
                        ? logsTab.theme.pal.accent
                        : logsTab.theme.pal.hairline
                }

                popup: Popup {
                    y: kindBox.height + 4
                    width: kindBox.width
                    padding: 4
                    implicitHeight: kindListView.contentHeight + 8

                    background: Rectangle {
                        radius: 8
                        color: logsTab.rgbaWithAlpha(logsTab.theme.pal.glassElevated, 0.97)
                        border.color: logsTab.theme.pal.hairline
                        border.width: 1
                    }

                    contentItem: ListView {
                        id: kindListView
                        implicitHeight: contentHeight
                        clip: true
                        model: kindBox.model
                        currentIndex: kindBox.highlightedIndex
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            required property string name
                            required property int index
                            readonly property bool isSelected: kindBox.currentIndex === index
                            readonly property bool isHighlighted: kindBox.highlightedIndex === index || rowMouse.containsMouse

                            width: kindListView.width
                            height: 30
                            radius: 6
                            color: isHighlighted
                                ? logsTab.theme.pal.accent
                                : (isSelected
                                    ? logsTab.rgbaWithAlpha(logsTab.theme.pal.surfaceAlt, 0.75)
                                    : "transparent")

                            Text {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: name
                                font: kindBox.font
                                verticalAlignment: Text.AlignVCenter
                                color: isHighlighted ? logsTab.theme.pal.accentText : logsTab.theme.pal.text
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    kindBox.currentIndex = index
                                    kindBox.activated(index)
                                    kindBox.popup.close()
                                }
                            }
                        }
                    }
                }
            }

            ComboBox {
                id: limitBox
                implicitWidth: 84
                implicitHeight: 32
                hoverEnabled: true
                font.family: logsTab.theme.fontFamily
                font.pixelSize: logsTab.theme.fontSize
                textRole: "name"
                valueRole: "name"
                model: ListModel {
                    ListElement { name: "100" }
                    ListElement { name: "250" }
                    ListElement { name: "500" }
                }
                currentIndex: 1
                onCurrentTextChanged: logsTab.controller.refreshStatusAndLogs(
                    Number(currentText), logsTab.currentKind, searchField.text
                )

                contentItem: Text {
                    leftPadding: 10
                    rightPadding: 26
                    text: limitBox.displayText
                    font: limitBox.font
                    color: logsTab.theme.pal.text
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

                indicator: Text {
                    z: 2
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "▾"
                    color: (limitBox.hovered || limitBox.popup.visible)
                        ? logsTab.theme.pal.accent
                        : logsTab.theme.pal.muted
                    font.pixelSize: 12
                }

                background: Rectangle {
                    radius: 7
                    color: logsTab.rgbaWithAlpha(logsTab.theme.pal.surface, 0.78)
                    border.width: 1
                    border.color: (limitBox.activeFocus || limitBox.popup.visible || limitBox.hovered)
                        ? logsTab.theme.pal.accent
                        : logsTab.theme.pal.hairline
                }

                popup: Popup {
                    y: limitBox.height + 4
                    width: limitBox.width
                    padding: 4
                    implicitHeight: limitListView.contentHeight + 8

                    background: Rectangle {
                        radius: 8
                        color: logsTab.rgbaWithAlpha(logsTab.theme.pal.glassElevated, 0.97)
                        border.color: logsTab.theme.pal.hairline
                        border.width: 1
                    }

                    contentItem: ListView {
                        id: limitListView
                        implicitHeight: contentHeight
                        clip: true
                        model: limitBox.model
                        currentIndex: limitBox.highlightedIndex
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            required property string name
                            required property int index
                            readonly property bool isSelected: limitBox.currentIndex === index
                            readonly property bool isHighlighted: limitBox.highlightedIndex === index || limitMouse.containsMouse

                            width: limitListView.width
                            height: 30
                            radius: 6
                            color: isHighlighted
                                ? logsTab.theme.pal.accent
                                : (isSelected
                                    ? logsTab.rgbaWithAlpha(logsTab.theme.pal.surfaceAlt, 0.75)
                                    : "transparent")

                            Text {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: name
                                font: limitBox.font
                                verticalAlignment: Text.AlignVCenter
                                color: isHighlighted ? logsTab.theme.pal.accentText : logsTab.theme.pal.text
                            }

                            MouseArea {
                                id: limitMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    limitBox.currentIndex = index
                                    limitBox.activated(index)
                                    limitBox.popup.close()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Log stream container
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 12
        color: rgbaWithAlpha(logsTab.theme.pal.glassSurface, 0.62)
        border.color: logsTab.theme.pal.hairline
        border.width: logsTab.controller.highContrast ? 2 : 1
        clip: true

        ListView {
            id: logList
            anchors.fill: parent
            anchors.margins: 8
            anchors.rightMargin: 18
            clip: true
            spacing: logsTab.controller.compactRows ? 3 : 5
            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 2400
            model: logsTab.controller.summaryText === "Logs closed." ? [] : logsTab.controller.logRows

            property bool userScrolling: false

            Timer {
                id: scrollFadeTimer
                interval: 550
                repeat: false
                onTriggered: logList.userScrolling = false
            }

            onFlickStarted: { logList.userScrolling = true; scrollFadeTimer.stop() }
            onFlickEnded: scrollFadeTimer.restart()
            onMovementStarted: { logList.userScrolling = true; scrollFadeTimer.stop() }
            onMovementEnded: scrollFadeTimer.restart()

            ScrollBar.vertical: ScrollBar {
                id: logScrollBar
                policy: logList.contentHeight > logList.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                hoverEnabled: true

                readonly property bool showBar: hovered || pressed || logRailHover.hovered || logList.userScrolling

                opacity: showBar ? 0.85 : 0.0
                Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }

                HoverHandler { id: logRailHover; target: logScrollBar; margin: 18 }

                contentItem: Rectangle {
                    implicitWidth: (logScrollBar.hovered || logScrollBar.pressed || logRailHover.hovered) ? 8 : 5
                    radius: width / 2
                    color: logScrollBar.pressed ? logsTab.theme.pal.accent
                         : (logScrollBar.hovered || logRailHover.hovered) ? logsTab.theme.pal.text
                         : logsTab.theme.pal.muted
                    Behavior on implicitWidth { NumberAnimation { duration: 150 } }
                }
            }

            delegate: Rectangle {
                required property string modelData
                readonly property var parts: modelData.split("|")
                readonly property string kind: logsTab.logKind(parts)
                readonly property color rail: logsTab.theme.railColor(kind)

                width: logList.width - 6
                height: logsTab.controller.compactRows ? 28 : (logsTab.controller.dyslexiaFriendly ? 44 : 36)
                radius: 8
                color: logsTab.frostedRowColor(parts, kind)
                border.color: logsTab.theme.pal.hairline
                border.width: logsTab.controller.highContrast ? 2 : 1
                clip: true

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 3
                    height: 1
                    color: logsTab.theme.pal.bevelTop
                    opacity: 0.45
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
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    Label {
                        text: parts.length > 3 ? parts[3] : ""
                        color: logsTab.theme.pal.muted
                        font.family: logsTab.theme.fontFamily
                        font.pixelSize: logsTab.theme.fontSize - 1
                        Layout.preferredWidth: 128
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        radius: 5
                        color: logsTab.theme.badgeBg(kind)
                        border.color: logsTab.rgbaWithAlpha(rail, 0.35)
                        border.width: 1
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: 22

                        Label {
                            anchors.centerIn: parent
                            text: kind
                            color: rail
                            font.family: logsTab.theme.fontFamily
                            font.bold: true
                            font.pixelSize: logsTab.theme.fontSize - 1
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: parts.length > 4 ? parts.slice(4).join("|") : ""
                        color: kind === "ERR" ? rail : logsTab.theme.pal.text
                        font.family: logsTab.theme.fontFamily
                        font.bold: kind === "SET" || kind === "ERR"
                        font.pixelSize: logsTab.theme.fontSize
                        font.wordSpacing: logsTab.controller.dyslexiaFriendly ? 4 : 0
                    }
                }
            }
        }
    }

    // Footer summary bar
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 8
        color: rgbaWithAlpha(logsTab.theme.pal.glassSurface, 0.72)
        border.color: logsTab.theme.pal.hairline
        border.width: 1

        Label {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 10
            text: logsTab.controller.summaryText
            color: logsTab.theme.pal.muted
            font.family: logsTab.theme.fontFamily
            font.pixelSize: logsTab.theme.fontSize - 1
            elide: Text.ElideRight
        }
    }
}