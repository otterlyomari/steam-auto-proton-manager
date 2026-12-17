import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import com.tidemere.steamautoproton 1.0

ApplicationWindow {
    id: root
    width: 1080
    height: 680
    visible: true
    title: "Steam Auto-Proton Manager"
    font.family: root.palFontFamily

    onClosing: function(close) {
        refreshTimer.running = false
        controller.closeLogsOnExit()
    }

    readonly property var paletteMap: ({
        "Emerald Frost": {
            bg: "#0c1411", surface: "#14221c", surfaceAlt: "#1b2d25",
            border: "#2b493c", text: "#e8f3ed", muted: "#92ada0",
            accent: "#34d399", accentText: "#06140e", danger: "#f87171"
        },
        "Midnight Slate": {
            bg: "#0b1017", surface: "#151d28", surfaceAlt: "#1d2736",
            border: "#2f4159", text: "#e6eef8", muted: "#8fa4bf",
            accent: "#58a6ff", accentText: "#07111e", danger: "#ff7b72"
        },
        "Sunset Berry": {
            bg: "#140e18", surface: "#1f1526", surfaceAlt: "#291c32",
            border: "#4a325c", text: "#f6ecfa", muted: "#b89ec7",
            accent: "#e879f9", accentText: "#19071d", danger: "#fb7185"
        }
    })
    readonly property var pal: paletteMap[controller.themeName] || paletteMap["Emerald Frost"]
    readonly property string palFontFamily: {
        if (controller.dyslexiaFriendly) return "OpenDyslexic"
        if (controller.fontFamily && controller.fontFamily.length > 0) return controller.fontFamily
        return Qt.application.font.family
    }
    property int palFontSize: controller.fontSize + (controller.dyslexiaFriendly ? 1 : 0)

    background: Rectangle { color: root.pal.bg }

    ProtonController {
        id: controller
        onAlertMessage: function(title, body) {
            alertDialog.title = title
            alertDialog.text = body
            alertDialog.open()
        }
    }

    Timer {
        id: refreshTimer
        interval: 5000
        running: true
        repeat: true
        onTriggered: controller.refreshStatusAndLogs(
            Number(limitBox.currentText),
            kindBox.currentText,
            searchField.text
        )
    }

    menuBar: MenuBar {
        font.family: root.palFontFamily
        Menu {
            title: "Settings"
            Action {
                text: "Appearance && Accessibility..."
                onTriggered: settingsDialog.open()
            }
        }
        Menu {
            title: "Help"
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

        TabBar {
            id: tabBar
            Layout.fillWidth: true
            TabButton { text: "Logs & Watcher"; font.family: root.palFontFamily }
            TabButton { text: "Rules"; font.family: root.palFontFamily }
            TabButton { text: "Config"; font.family: root.palFontFamily }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: tabBar.currentIndex

            // Tab 0: Logs & Watcher
            ColumnLayout {
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: controller.statusText
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.bold: true
                        font.pixelSize: root.palFontSize
                        Accessible.name: "Watcher status"
                    }
                    Item { Layout.fillWidth: true }
                    Button {
                        text: "Dry-Run"
                        font.family: root.palFontFamily
                        onClicked: controller.dryRun()
                        Accessible.name: "Dry-Run"
                    }
                    Button {
                        text: "Trigger Service"
                        highlighted: true
                        font.family: root.palFontFamily
                        onClicked: controller.triggerServiceNow()
                        Accessible.name: "Trigger Service"
                    }
                    Button {
                        text: "Force Re-Map"
                        font.family: root.palFontFamily
                        onClicked: confirmForceDialog.open()
                        Accessible.name: "Force Re-Map"
                    }
                    Button {
                        text: "Refresh"
                        font.family: root.palFontFamily
                        onClicked: controller.refreshLogsNow(
                            Number(limitBox.currentText), kindBox.currentText, searchField.text
                        )
                        Accessible.name: "Refresh"
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "Search game name, AppID, or Proton build..."
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                        onTextChanged: controller.refreshStatusAndLogs(
                            Number(limitBox.currentText), kindBox.currentText, text
                        )
                    }
                    ComboBox {
                        id: kindBox
                        font.family: root.palFontFamily
                        model: ["ALL", "SET", "KEEP", "SKIP", "ERR", "INFO"]
                        onCurrentTextChanged: controller.refreshStatusAndLogs(
                            Number(limitBox.currentText), currentText, searchField.text
                        )
                    }
                    ComboBox {
                        id: limitBox
                        font.family: root.palFontFamily
                        model: ["100", "250", "500"]
                        currentIndex: 1
                        onCurrentTextChanged: controller.refreshStatusAndLogs(
                            Number(currentText), kindBox.currentText, searchField.text
                        )
                    }
                }

                ListView {
                    id: logList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: controller.compactRows ? 2 : 4
                    model: controller.summaryText === "Logs closed." ? [] : controller.logRows
                    delegate: Rectangle {
                        required property string modelData
                        readonly property var parts: modelData.split("|")
                        width: logList.width
                        height: (controller.compactRows ? 26 : (controller.dyslexiaFriendly ? 42 : 34))
                        radius: 6
                        color: parts.length > 1 && parts[1] !== "transparent" ? parts[1] : root.pal.surfaceAlt
                        border.color: root.pal.border
                        border.width: controller.highContrast ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 10
                            Label {
                                text: parts.length > 3 ? parts[3] : ""
                                color: parts.length > 2 ? parts[2] : root.pal.text
                                font.family: root.palFontFamily
                                font.pixelSize: root.palFontSize - 1
                            }
                            Label {
                                text: parts.length > 0 ? parts[0] : ""
                                color: parts.length > 2 ? parts[2] : root.pal.text
                                font.family: root.palFontFamily
                                font.bold: true
                                font.pixelSize: root.palFontSize
                            }
                            Label {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: parts.length > 4 ? parts.slice(4).join("|") : ""
                                color: parts.length > 2 ? parts[2] : root.pal.text
                                font.family: root.palFontFamily
                                font.pixelSize: root.palFontSize
                                font.wordSpacing: controller.dyslexiaFriendly ? 4 : 0
                            }
                        }
                    }
                }

                Label {
                    text: controller.summaryText
                    color: root.pal.muted
                    font.family: root.palFontFamily
                    font.pixelSize: root.palFontSize - 1
                }
            }

            // Tab 1: Rules
            ColumnLayout {
                spacing: 10
                GridLayout {
                    columns: 2
                    rowSpacing: 10
                    columnSpacing: 12

                    Label {
                        text: "RTSP keywords:"
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                    }
                    TextField {
                        id: rtspField
                        Layout.fillWidth: true
                        text: controller.rtspKeywords
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                        Binding {
                            target: controller
                            property: "rtspKeywords"
                            value: rtspField.text
                            when: rtspField.activeFocus
                        }
                    }

                    Label {
                        text: "Lina keywords:"
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                    }
                    TextField {
                        id: linaField
                        Layout.fillWidth: true
                        text: controller.linaKeywords
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                        Binding {
                            target: controller
                            property: "linaKeywords"
                            value: linaField.text
                            when: linaField.activeFocus
                        }
                    }

                    Label {
                        text: "Skip AppIDs:"
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                    }
                    TextField {
                        id: skipAppidsField
                        Layout.fillWidth: true
                        text: controller.skipAppids
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                        Binding {
                            target: controller
                            property: "skipAppids"
                            value: skipAppidsField.text
                            when: skipAppidsField.activeFocus
                        }
                    }

                    Label {
                        text: "Skip utility keywords:"
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                    }
                    TextField {
                        id: skipKeywordsField
                        Layout.fillWidth: true
                        text: controller.skipKeywords
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                        Binding {
                            target: controller
                            property: "skipKeywords"
                            value: skipKeywordsField.text
                            when: skipKeywordsField.activeFocus
                        }
                    }
                }
                RowLayout {
                    Item { Layout.fillWidth: true }
                    Button {
                        text: "Save Rules"
                        highlighted: true
                        font.family: root.palFontFamily
                        onClicked: controller.saveRulesAndConfig()
                    }
                }
                Item { Layout.fillHeight: true }
            }

            // Tab 2: Config
            ColumnLayout {
                spacing: 10
                RowLayout {
                    Label {
                        text: "Max config.vdf backups:"
                        color: root.pal.text
                        font.family: root.palFontFamily
                        font.pixelSize: root.palFontSize
                    }
                    SpinBox {
                        id: maxBackupsSpinBox
                        from: 1
                        to: 50
                        value: controller.maxBackups
                        font.family: root.palFontFamily
                        Binding {
                            target: controller
                            property: "maxBackups"
                            value: maxBackupsSpinBox.value
                            when: maxBackupsSpinBox.activeFocus
                        }
                    }
                }
                RowLayout {
                    Item { Layout.fillWidth: true }
                    Button {
                        text: "Save Config"
                        highlighted: true
                        font.family: root.palFontFamily
                        onClicked: controller.saveRulesAndConfig()
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        Label {
            visible: controller.showFooterCredits
            Layout.alignment: Qt.AlignHCenter
            text: "Steam Auto-Proton Manager  (Prototype)"
            color: root.pal.muted
            font.family: root.palFontFamily
            font.pixelSize: 11
        }
    }

    Dialog {
        id: settingsDialog
        title: "Appearance & Accessibility Settings"
        modal: true
        standardButtons: Dialog.Save | Dialog.Cancel
        ColumnLayout {
            spacing: 8
            ComboBox {
                id: themeBox
                font.family: root.palFontFamily
                model: ["Emerald Frost", "Midnight Slate", "Sunset Berry"]
                currentIndex: Math.max(0, model.indexOf(controller.themeName))
            }
            TextField {
                id: fontField
                placeholderText: "Font family (e.g. Sans Serif, Open-Dyslexic, JetBrainsMono NF)"
                text: controller.fontFamily
                font.family: root.palFontFamily
            }
            CheckBox { id: dyslexiaBox; text: "Dyslexia-friendly spacing"; font.family: root.palFontFamily; checked: controller.dyslexiaFriendly }
            CheckBox { id: contrastBox; text: "High-contrast log colors"; font.family: root.palFontFamily; checked: controller.highContrast }
            CheckBox { id: compactBox; text: "Compact log rows"; font.family: root.palFontFamily; checked: controller.compactRows }
            CheckBox { id: footerBox; text: "Show bottom credits bar"; font.family: root.palFontFamily; checked: controller.showFooterCredits }
            CheckBox { id: srBox; text: "Screen-reader labels & hints"; font.family: root.palFontFamily; checked: controller.screenReaderHints }
        }
        onAccepted: {
            controller.themeName = themeBox.currentText
            controller.fontFamily = fontField.text
            controller.dyslexiaFriendly = dyslexiaBox.checked
            controller.highContrast = contrastBox.checked
            controller.compactRows = compactBox.checked
            controller.showFooterCredits = footerBox.checked
            controller.screenReaderHints = srBox.checked
            controller.saveUiSettings()
        }
    }

    Dialog {
        id: creditsDialog
        title: "Credits — Steam Auto-Proton Manager"
        modal: true
        standardButtons: Dialog.Ok
        ColumnLayout {
            spacing: 8
            Label { text: "Steam Auto-Proton Manager"; font.family: root.palFontFamily; font.bold: true; font.pixelSize: 18 }
            // --- Optional Credits Image Slot (Uncomment when ready to add an image) ---
            // Image {
            //     source: "file:///path/to/credits-banner.png"
            //     fillMode: Image.PreserveAspectFit
            //     Layout.preferredWidth: 420
            //     Layout.preferredHeight: 180
            // }
            Label { text: "Author: Omari Tidemere"; font.family: root.palFontFamily }
            Label { text: "Stack: Rust, CXX-Qt, Qt 6 / QML, systemd --user"; font.family: root.palFontFamily }
        }
    }

    Dialog {
        id: confirmForceDialog
        title: "Confirm Force Re-Map"
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        Label { text: "Re-evaluate and overwrite existing Proton mappings in config.vdf?"; font.family: root.palFontFamily }
        onAccepted: controller.forceRemap(true)
    }

    MessageDialog {
        id: alertDialog
    }
}