import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ScrollView {
    id: configTab
    required property var controller
    required property var theme

    contentWidth: availableWidth
    clip: true

    ColumnLayout {
        width: configTab.availableWidth
        spacing: 12

        // Paths & watcher configuration card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: pathsCol.implicitHeight + 28
            radius: 12
            color: configTab.theme.glass(configTab.theme.pal.glassElevated, 0.88)
            border.color: configTab.theme.pal.hairline
            border.width: configTab.controller.highContrast ? 2 : 1

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 1
                height: 1
                color: configTab.theme.pal.bevelTop
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                radius: 2
                color: configTab.theme.pal.accent
            }

            ColumnLayout {
                id: pathsCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Label {
                    text: "Steam Paths & Watcher"
                    color: configTab.theme.pal.text
                    font.family: configTab.theme.fontFamily
                    font.bold: true
                    font.pixelSize: configTab.theme.fontSize + 2
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 10

                    Label {
                        text: "Steam Directory"
                        color: configTab.theme.pal.muted
                        font.family: configTab.theme.fontFamily
                        font.pixelSize: configTab.theme.fontSize
                    }
                    TextField {
                        id: steamDirField
                        Layout.fillWidth: true
                        implicitHeight: 34
                        text: configTab.controller.steamDir || ""
                        color: configTab.theme.pal.text
                        font.family: configTab.theme.fontFamily
                        font.pixelSize: configTab.theme.fontSize
                        background: Rectangle {
                            radius: 7
                            color: configTab.theme.glass(configTab.theme.pal.surface, 0.75)
                            border.color: steamDirField.activeFocus ? configTab.theme.pal.accent : configTab.theme.pal.hairline
                            border.width: 1
                        }
                    }

                    Label {
                        text: "config.vdf Path"
                        color: configTab.theme.pal.muted
                        font.family: configTab.theme.fontFamily
                        font.pixelSize: configTab.theme.fontSize
                    }
                    TextField {
                        id: configVdfField
                        Layout.fillWidth: true
                        implicitHeight: 34
                        text: configTab.controller.configVdf || ""
                        color: configTab.theme.pal.text
                        font.family: configTab.theme.fontFamily
                        font.pixelSize: configTab.theme.fontSize
                        background: Rectangle {
                            radius: 7
                            color: configTab.theme.glass(configTab.theme.pal.surface, 0.75)
                            border.color: configVdfField.activeFocus ? configTab.theme.pal.accent : configTab.theme.pal.hairline
                            border.width: 1
                        }
                    }

                    Label {
                        text: "Max Backups"
                        color: configTab.theme.pal.muted
                        font.family: configTab.theme.fontFamily
                        font.pixelSize: configTab.theme.fontSize
                    }
                    SpinBox {
                        id: maxBackupsSpin
                        from: 1
                        to: 100
                        value: configTab.controller.maxBackups || 10
                        editable: true
                        font.family: configTab.theme.fontFamily
                        implicitHeight: 34

                        contentItem: TextInput {
                            text: maxBackupsSpin.textFromValue(maxBackupsSpin.value, maxBackupsSpin.locale)
                            font: maxBackupsSpin.font
                            color: configTab.theme.pal.text
                            horizontalAlignment: Qt.AlignHCenter
                            verticalAlignment: Qt.AlignVCenter
                            readOnly: !maxBackupsSpin.editable
                            validator: maxBackupsSpin.validator
                            inputMethodHints: Qt.ImhDigitsOnly
                        }

                        up.indicator: Rectangle {
                            x: parent.width - width
                            height: parent.height
                            width: 28
                            radius: 6
                            color: configTab.theme.glass(configTab.theme.pal.glassElevated, 0.7)
                            border.color: configTab.theme.pal.hairline
                            Text {
                                anchors.centerIn: parent
                                text: "+"
                                color: configTab.theme.pal.text
                                font.pixelSize: 15
                            }
                        }

                        down.indicator: Rectangle {
                            x: 0
                            height: parent.height
                            width: 28
                            radius: 6
                            color: configTab.theme.glass(configTab.theme.pal.glassElevated, 0.7)
                            border.color: configTab.theme.pal.hairline
                            Text {
                                anchors.centerIn: parent
                                text: "−"
                                color: configTab.theme.pal.text
                                font.pixelSize: 15
                            }
                        }

                        background: Rectangle {
                            radius: 7
                            color: configTab.theme.glass(configTab.theme.pal.surface, 0.75)
                            border.color: maxBackupsSpin.activeFocus ? configTab.theme.pal.accent : configTab.theme.pal.hairline
                            border.width: 1
                        }
                    }
                }
            }
        }

        // Write behavior card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: writeCol.implicitHeight + 28
            radius: 12
            color: configTab.theme.glass(configTab.theme.pal.glassSurface, 0.82)
            border.color: configTab.theme.pal.hairline
            border.width: configTab.controller.highContrast ? 2 : 1

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                radius: 2
                color: configTab.theme.pal.railKeep
            }

            ColumnLayout {
                id: writeCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Label {
                    text: "Write & Safety Options"
                    color: configTab.theme.pal.text
                    font.family: configTab.theme.fontFamily
                    font.bold: true
                    font.pixelSize: configTab.theme.fontSize + 2
                }

                CheckBox {
                    id: liveWriteBox
                    text: "Allow live writes while Steam is running (Not recommended)"
                    checked: Boolean(configTab.controller.liveWrite)
                    hoverEnabled: true
                    font.family: configTab.theme.fontFamily
                    font.pixelSize: configTab.theme.fontSize

                    readonly property color baseAlt: Qt.color(configTab.theme.pal.surfaceAlt)
                    readonly property color accent: configTab.theme.pal.accent
                    readonly property color accentText: configTab.theme.pal.accentText

                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        x: liveWriteBox.leftPadding
                        y: parent.height / 2 - height / 2
                        radius: 6
                        border.width: 1
                        border.color: (liveWriteBox.checked || liveWriteBox.hovered || liveWriteBox.activeFocus)
                            ? liveWriteBox.accent
                            : configTab.theme.pal.hairline
                        color: liveWriteBox.checked
                            ? (liveWriteBox.down ? Qt.darker(liveWriteBox.accent, 1.15) : liveWriteBox.accent)
                            : (liveWriteBox.hovered
                                ? liveWriteBox.baseAlt
                                : Qt.rgba(liveWriteBox.baseAlt.r, liveWriteBox.baseAlt.g, liveWriteBox.baseAlt.b, 0.72))

                        Text {
                            anchors.centerIn: parent
                            visible: liveWriteBox.checked
                            text: "✓"
                            color: liveWriteBox.accentText
                            font.bold: true
                            font.pixelSize: 13
                        }
                    }

                    contentItem: Text {
                        text: liveWriteBox.text
                        color: configTab.theme.pal.text
                        font: liveWriteBox.font
                        leftPadding: liveWriteBox.indicator.width + 8
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                CheckBox {
                    id: footerCreditsBox
                    text: "Show footer credits"
                    checked: Boolean(configTab.controller.showFooterCredits)
                    hoverEnabled: true
                    font.family: configTab.theme.fontFamily
                    font.pixelSize: configTab.theme.fontSize

                    readonly property color baseAlt: Qt.color(configTab.theme.pal.surfaceAlt)
                    readonly property color accent: configTab.theme.pal.accent
                    readonly property color accentText: configTab.theme.pal.accentText

                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        x: footerCreditsBox.leftPadding
                        y: parent.height / 2 - height / 2
                        radius: 6
                        border.width: 1
                        border.color: (footerCreditsBox.checked || footerCreditsBox.hovered || footerCreditsBox.activeFocus)
                            ? footerCreditsBox.accent
                            : configTab.theme.pal.hairline
                        color: footerCreditsBox.checked
                            ? (footerCreditsBox.down ? Qt.darker(footerCreditsBox.accent, 1.15) : footerCreditsBox.accent)
                            : (footerCreditsBox.hovered
                                ? footerCreditsBox.baseAlt
                                : Qt.rgba(footerCreditsBox.baseAlt.r, footerCreditsBox.baseAlt.g, footerCreditsBox.baseAlt.b, 0.72))

                        Text {
                            anchors.centerIn: parent
                            visible: footerCreditsBox.checked
                            text: "✓"
                            color: footerCreditsBox.accentText
                            font.bold: true
                            font.pixelSize: 13
                        }
                    }

                    contentItem: Text {
                        text: footerCreditsBox.text
                        color: configTab.theme.pal.text
                        font: footerCreditsBox.font
                        leftPadding: footerCreditsBox.indicator.width + 8
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }

                    GlassButton {
                        id: saveConfigBtn
                        theme: configTab.theme
                        variant: "primary"
                        text: "Save Config"
                        implicitWidth: 120
                        implicitHeight: 34
                        onClicked: {
                            configTab.controller.steamDir = steamDirField.text
                            configTab.controller.configVdf = configVdfField.text
                            configTab.controller.maxBackups = maxBackupsSpin.value
                            configTab.controller.liveWrite = liveWriteBox.checked
                            configTab.controller.showFooterCredits = footerCreditsBox.checked
                            configTab.controller.saveRulesAndConfig()
                        }
                    }
                }
            }
        }
    }
}