import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ScrollView {
    id: rulesTab
    required property var controller
    required property var theme

    contentWidth: availableWidth
    clip: true

    ColumnLayout {
        width: rulesTab.availableWidth
        spacing: 12

        // Target compatibility card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: targetCol.implicitHeight + 28
            radius: 12
            color: rulesTab.theme.glass(rulesTab.theme.pal.glassElevated, 0.88)
            border.color: rulesTab.theme.pal.hairline
            border.width: rulesTab.theme.controller.highContrast ? 2 : 1

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 1
                height: 1
                color: rulesTab.theme.pal.bevelTop
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                radius: 2
                color: rulesTab.theme.pal.accent
            }

            ColumnLayout {
                id: targetCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Label {
                    text: "Proton Target & Priority"
                    color: rulesTab.theme.pal.text
                    font.family: rulesTab.theme.fontFamily
                    font.bold: true
                    font.pixelSize: rulesTab.theme.fontSize + 2
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 10

                    Label {
                        text: "Target Tool"
                        color: rulesTab.theme.pal.muted
                        font.family: rulesTab.theme.fontFamily
                        font.pixelSize: rulesTab.theme.fontSize
                    }
                    TextField {
                        id: targetToolField
                        Layout.fillWidth: true
                        implicitHeight: 34
                        text: rulesTab.controller.targetTool || ""
                        color: rulesTab.theme.pal.text
                        font.family: rulesTab.theme.fontFamily
                        font.pixelSize: rulesTab.theme.fontSize
                        background: Rectangle {
                            radius: 7
                            color: rulesTab.theme.glass(rulesTab.theme.pal.surface, 0.75)
                            border.color: targetToolField.activeFocus ? rulesTab.theme.pal.accent : rulesTab.theme.pal.hairline
                            border.width: 1
                        }
                    }

                    Label {
                        text: "Priority"
                        color: rulesTab.theme.pal.muted
                        font.family: rulesTab.theme.fontFamily
                        font.pixelSize: rulesTab.theme.fontSize
                    }
                    TextField {
                        id: priorityField
                        Layout.fillWidth: true
                        implicitHeight: 34
                        text: rulesTab.controller.priority || ""
                        color: rulesTab.theme.pal.text
                        font.family: rulesTab.theme.fontFamily
                        font.pixelSize: rulesTab.theme.fontSize
                        background: Rectangle {
                            radius: 7
                            color: rulesTab.theme.glass(rulesTab.theme.pal.surface, 0.75)
                            border.color: priorityField.activeFocus ? rulesTab.theme.pal.accent : rulesTab.theme.pal.hairline
                            border.width: 1
                        }
                    }
                }
            }
        }

        // Exclusion rules card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: skipCol.implicitHeight + 28
            radius: 12
            color: rulesTab.theme.glass(rulesTab.theme.pal.glassSurface, 0.82)
            border.color: rulesTab.theme.pal.hairline
            border.width: rulesTab.theme.controller.highContrast ? 2 : 1

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                radius: 2
                color: rulesTab.theme.pal.railSkip
            }

            ColumnLayout {
                id: skipCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Label {
                    text: "Skip Rules (CLI & GUI Parity)"
                    color: rulesTab.theme.pal.text
                    font.family: rulesTab.theme.fontFamily
                    font.bold: true
                    font.pixelSize: rulesTab.theme.fontSize + 2
                }

                Label {
                    text: "Excluded AppIDs (comma-separated)"
                    color: rulesTab.theme.pal.muted
                    font.family: rulesTab.theme.fontFamily
                    font.pixelSize: rulesTab.theme.fontSize - 1
                }
                TextField {
                    id: skipAppIdsField
                    Layout.fillWidth: true
                    implicitHeight: 34
                    text: rulesTab.controller.skipAppids || ""
                    color: rulesTab.theme.pal.text
                    font.family: rulesTab.theme.fontFamily
                    font.pixelSize: rulesTab.theme.fontSize
                    background: Rectangle {
                        radius: 7
                        color: rulesTab.theme.glass(rulesTab.theme.pal.surface, 0.75)
                        border.color: skipAppIdsField.activeFocus ? rulesTab.theme.pal.accent : rulesTab.theme.pal.hairline
                        border.width: 1
                    }
                }

                Label {
                    text: "Excluded Keywords (comma-separated)"
                    color: rulesTab.theme.pal.muted
                    font.family: rulesTab.theme.fontFamily
                    font.pixelSize: rulesTab.theme.fontSize - 1
                }
                TextField {
                    id: skipKeywordsField
                    Layout.fillWidth: true
                    implicitHeight: 34
                    text: rulesTab.controller.skipKeywords || ""
                    color: rulesTab.theme.pal.text
                    font.family: rulesTab.theme.fontFamily
                    font.pixelSize: rulesTab.theme.fontSize
                    background: Rectangle {
                        radius: 7
                        color: rulesTab.theme.glass(rulesTab.theme.pal.surface, 0.75)
                        border.color: skipKeywordsField.activeFocus ? rulesTab.theme.pal.accent : rulesTab.theme.pal.hairline
                        border.width: 1
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    GlassButton {
                        theme: logsTab.theme
                        variant: "primary"
                        text: "Save Rules"
                        implicitWidth: 96
                        implicitHeight: 34
                        Accessible.name: "Dry-Run"
                        onClicked: {
                            rulesTab.controller.targetTool = targetToolField.text
                            rulesTab.controller.priority = priorityField.text
                            rulesTab.controller.skipAppids = skipAppIdsField.text
                            rulesTab.controller.skipKeywords = skipKeywordsField.text
                            rulesTab.controller.saveRulesAndConfig()
                        }
                    }
                }
            }
        }
    }
}