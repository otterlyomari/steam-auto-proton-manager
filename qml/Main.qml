import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import com.tidemere.steamautoproton 1.0

ApplicationWindow {
    id: root
    width: 1080
    height: 680
    visible: true
    title: "Steam Auto-Proton Manager"
    font.family: theme.fontFamily

    onClosing: function(close) {
        refreshTimer.running = false
        if (dryRunPreviewWindow.visible) {
            dryRunPreviewWindow.close()
        }
        controller.closeLogsOnExit()
    }

    background: Rectangle {
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: theme.glass(theme.pal.glassElevated, controller.highContrast ? 0.98 : 0.78)
                }
                GradientStop {
                    position: 0.35
                    color: theme.glass(theme.pal.glassSurface, controller.highContrast ? 0.98 : 0.68)
                }
                GradientStop {
                    position: 1.0
                    color: theme.glass(theme.pal.bg, controller.highContrast ? 0.99 : 0.76)
                }
            }
        }

        // Subtle top glass catchlight across the main viewport
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: theme.pal.bevelTop
            opacity: 0.7
        }
    }

    ProtonController {
        id: controller
        onAlertMessage: function(title, body) {
            if (title === "Dry-Run Preview") {
                return
            }
            alertDialog.title = title
            alertDialog.text = body
            alertDialog.open()
        }
    }

    Theme {
        id: theme
        controller: controller
    }

    Timer {
        id: refreshTimer
        interval: 5000
        running: true
        repeat: true
        onTriggered: controller.refreshStatusAndLogs(
            logsTab.currentLimit,
            logsTab.currentKind,
            logsTab.currentQuery
        )
    }

    menuBar: MenuBar {
        id: mainMenuBar
        font.family: theme.fontFamily
        font.pixelSize: theme.fontSize

        background: Rectangle {
            implicitHeight: 30
            color: theme.glass(theme.pal.glassElevated, 0.94)

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: theme.pal.hairline
            }
        }

        delegate: MenuBarItem {
            id: menuBarItem
            padding: 6
            horizontalPadding: 12

            contentItem: Text {
                text: menuBarItem.text
                font: menuBarItem.font
                color: menuBarItem.highlighted ? theme.pal.accentText : theme.pal.text
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                radius: 6
                color: menuBarItem.highlighted
                    ? theme.pal.accent
                    : (menuBarItem.hovered
                        ? Qt.rgba(
                              Qt.color(theme.pal.surfaceAlt).r,
                              Qt.color(theme.pal.surfaceAlt).g,
                              Qt.color(theme.pal.surfaceAlt).b,
                              0.72
                          )
                        : "transparent")
            }
        }

        Menu {
            title: "Settings"

            background: Rectangle {
                implicitWidth: 235
                radius: 8
                color: theme.glass(theme.pal.glassElevated, 0.96)
                border.color: theme.pal.hairline
                border.width: 1
            }

            delegate: MenuItem {
                id: settingsMenuItem
                implicitHeight: 34
                padding: 8
                horizontalPadding: 12

                contentItem: Text {
                    text: settingsMenuItem.text
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSize
                    color: settingsMenuItem.highlighted ? theme.pal.accentText : theme.pal.text
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 6
                    color: settingsMenuItem.highlighted
                        ? theme.pal.accent
                        : (settingsMenuItem.hovered
                            ? Qt.rgba(
                                  Qt.color(theme.pal.surfaceAlt).r,
                                  Qt.color(theme.pal.surfaceAlt).g,
                                  Qt.color(theme.pal.surfaceAlt).b,
                                  0.72
                              )
                            : "transparent")
                }
            }

            Action {
                text: "Appearance && Accessibility..."
                onTriggered: settingsDialog.open()
            }
        }

        Menu {
            title: "Help"

            background: Rectangle {
                implicitWidth: 165
                radius: 8
                color: theme.glass(theme.pal.glassElevated, 0.96)
                border.color: theme.pal.hairline
                border.width: 1
            }

            delegate: MenuItem {
                id: helpMenuItem
                implicitHeight: 34
                padding: 8
                horizontalPadding: 12

                contentItem: Text {
                    text: helpMenuItem.text
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSize
                    color: helpMenuItem.highlighted ? theme.pal.accentText : theme.pal.text
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 6
                    color: helpMenuItem.highlighted
                        ? theme.pal.accent
                        : (helpMenuItem.hovered
                            ? Qt.rgba(
                                  Qt.color(theme.pal.surfaceAlt).r,
                                  Qt.color(theme.pal.surfaceAlt).g,
                                  Qt.color(theme.pal.surfaceAlt).b,
                                  0.72
                              )
                            : "transparent")
                }
            }

            Action {
                text: "Credits..."
                onTriggered: creditsDialog.open()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 48
            radius: 12
            color: theme.glass(theme.pal.glassElevated, 0.88)
            border.color: theme.pal.hairline
            border.width: controller.highContrast ? 2 : 1

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 1
                height: 1
                color: theme.pal.bevelTop
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 10
                spacing: 10

                TabBar {
                    id: mainTabBar
                    Layout.fillWidth: true
                    implicitHeight: 40
                    spacing: 4

                    background: Rectangle {
                        radius: 10
                        color: theme.glass(theme.pal.glassElevated, 0.85)
                        border.color: theme.pal.hairline
                        border.width: 1

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 1
                            height: 1
                            color: theme.pal.bevelTop
                        }
                    }

                    Repeater {
                        model: ["Logs & Watcher", "Rules", "Config"]

                        TabButton {
                            id: tabBtn
                            required property string modelData
                            required property int index
                            readonly property bool isActive: checked === true
                            text: modelData
                            implicitHeight: 36

                            contentItem: Text {
                                text: tabBtn.text
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSize
                                font.weight: tabBtn.isActive ? Font.DemiBold : Font.Normal
                                color: tabBtn.isActive
                                    ? theme.pal.text
                                    : (tabBtn.hovered ? theme.pal.text : theme.pal.muted)
                                opacity: tabBtn.isActive ? 1.0 : (tabBtn.hovered ? 0.92 : 0.82)
                            }

                            background: Rectangle {
                                radius: 8
                                color: tabBtn.isActive
                                    ? theme.glass(theme.pal.surface, 0.92)
                                    : (tabBtn.hovered ? theme.glass(theme.pal.surface, 0.45) : "transparent")
                                border.width: tabBtn.isActive ? 1 : 0
                                border.color: tabBtn.isActive ? theme.pal.hairline : "transparent"

                                Rectangle {
                                    visible: tabBtn.isActive
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    height: 2
                                    radius: 1
                                    color: theme.pal.accent
                                }
                            }
                        }
                    }
                }

                // Subtle divider between navigation and appearance toggle
                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 22
                    color: theme.pal.hairline
                }

                // Segmented glass Sun / Moon toggle
                Item {
                    id: themeSegmentedToggle
                    Layout.preferredWidth: 68
                    Layout.preferredHeight: 32

                    property bool hovered: false

                    ToolTip.visible: hovered
                    ToolTip.text: theme.darkMode ? "Switch to light glass" : "Switch to dark glass"

                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: theme.glass(theme.pal.surface, 0.78)
                        border.color: themeSegmentedToggle.hovered ? theme.pal.accent : theme.pal.hairline
                        border.width: 1
                    }

                    // Sliding active thumb
                    Rectangle {
                        width: 30
                        height: 26
                        y: 3
                        x: theme.darkMode ? 35 : 3
                        radius: 13
                        color: theme.glass(theme.pal.glassElevated, 0.96)
                        border.color: theme.pal.hairline
                        border.width: 1

                        Behavior on x {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                    }

                    Row {
                        anchors.fill: parent

                        // Light / Sun slot
                        Item {
                            width: parent.width / 2
                            height: parent.height

                            Text {
                                anchors.centerIn: parent
                                text: "☀"
                                font.pixelSize: 16
                                color: !theme.darkMode ? theme.pal.accent : theme.pal.muted
                                opacity: !theme.darkMode ? 1.0 : 0.65
                            }
                        }

                        // Dark / Moon slot
                        Item {
                            width: parent.width / 2
                            height: parent.height

                            Text {
                                anchors.centerIn: parent
                                text: "☾"
                                font.pixelSize: 16
                                color: theme.darkMode ? theme.pal.accent : theme.pal.muted
                                opacity: theme.darkMode ? 1.0 : 0.65
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: themeSegmentedToggle.hovered = true
                        onExited: themeSegmentedToggle.hovered = false
                        onClicked: theme.lightVariant = !theme.lightVariant
                    }
                }
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: mainTabBar.currentIndex

            LogsTab {
                id: logsTab
                controller: controller
                theme: theme
                onRequestForceRemap: confirmForceDialog.open()
                onDryRunRequested: function(output) {
                    dryRunPreviewWindow.previewText = output
                    dryRunPreviewWindow.show()
                    dryRunPreviewWindow.raise()
                    dryRunPreviewWindow.requestActivate()
                }
            }

            RulesTab {
                controller: controller
                theme: theme
            }

            ConfigTab {
                controller: controller
                theme: theme
            }
        }

        Rectangle {
            visible: controller.showFooterCredits
            Layout.alignment: Qt.AlignHCenter
            radius: 999
            implicitWidth: footerLabel.implicitWidth + 20
            implicitHeight: 24
            color: theme.glass(theme.pal.glassSurface, 0.72)
            border.color: theme.pal.hairline
            border.width: 1

            Label {
                id: footerLabel
                anchors.centerIn: parent
                text: "Steam Auto-Proton Manager  (Prototype)"
                color: theme.pal.muted
                font.family: theme.fontFamily
                font.pixelSize: 11
            }
        }
    }

    SettingsDialog {
        id: settingsDialog
        controller: controller
        theme: theme
    }

    CreditsDialog {
        id: creditsDialog
        controller: controller
        theme: theme
    }

    ConfirmForceDialog {
        id: confirmForceDialog
        controller: controller
        theme: theme
    }

    DryRunPreviewWindow {
        id: dryRunPreviewWindow
        controller: controller
        theme: theme
    }

    Dialog {
        id: alertDialog
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(460, root.width - 48)
        padding: 18

        property string text: ""

        background: Rectangle {
            radius: 12
            color: theme.glass(theme.pal.glassElevated, 0.96)
            border.color: theme.pal.hairline
            border.width: 1
        }

        header: Label {
            text: alertDialog.title
            padding: 16
            bottomPadding: 6
            color: theme.pal.text
            font.family: theme.fontFamily
            font.bold: true
            font.pixelSize: theme.fontSize + 2
        }

        contentItem: Label {
            text: alertDialog.text
            wrapMode: Text.Wrap
            color: theme.pal.text
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSize
        }

        footer: RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 14
            Layout.topMargin: 6

            Item { Layout.fillWidth: true }

            GlassButton {
                theme: theme
                variant: "primary"
                text: "OK"
                onClicked: alertDialog.accept()
            }
        }
    }
}