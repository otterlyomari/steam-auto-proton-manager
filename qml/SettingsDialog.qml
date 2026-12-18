import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: settingsDialog
    title: "Appearance & Accessibility"
    modal: true
    standardButtons: Dialog.Ok | Dialog.Cancel

    required property var controller
    required property var theme

    width: 480

    background: Rectangle {
        radius: 14
        color: settingsDialog.theme.glass(settingsDialog.theme.pal.glassSurface, 0.90)
        border.color: settingsDialog.theme.pal.hairline
        border.width: settingsDialog.controller.highContrast ? 2 : 1
    }

    header: Rectangle {
        implicitHeight: 46
        radius: 14
        color: settingsDialog.theme.glass(settingsDialog.theme.pal.glassElevated, 0.95)

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 1
            color: settingsDialog.theme.pal.bevelTop
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 16
            text: settingsDialog.title
            color: settingsDialog.theme.pal.text
            font.family: settingsDialog.theme.fontFamily
            font.bold: true
            font.pixelSize: settingsDialog.theme.fontSize + 2
        }
    }

    contentItem: ColumnLayout {
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: "Palette"
                color: settingsDialog.theme.pal.muted
                font.family: settingsDialog.theme.fontFamily
                Layout.preferredWidth: 130
            }
            ComboBox {
                id: paletteBox
                Layout.fillWidth: true
                model: ["Emerald Frost", "Midnight Slate", "Sunset Berry"]
                currentIndex: Math.max(0, model.indexOf(settingsDialog.controller.themeName))
                font.family: settingsDialog.theme.fontFamily
            }
        }

        CheckBox {
            id: lightGlassBox
            text: "Frosted light variant"
            checked: settingsDialog.theme.lightVariant
            font.family: settingsDialog.theme.fontFamily
            contentItem: Text {
                text: lightGlassBox.text
                color: settingsDialog.theme.pal.text
                font: lightGlassBox.font
                leftPadding: lightGlassBox.indicator.width + 8
            }
        }

        CheckBox {
            id: compactBox
            text: "Compact rows"
            checked: Boolean(settingsDialog.controller.compactRows)
            font.family: settingsDialog.theme.fontFamily
            contentItem: Text {
                text: compactBox.text
                color: settingsDialog.theme.pal.text
                font: compactBox.font
                leftPadding: compactBox.indicator.width + 8
            }
        }

        CheckBox {
            id: highContrastBox
            text: "High contrast borders"
            checked: Boolean(settingsDialog.controller.highContrast)
            font.family: settingsDialog.theme.fontFamily
            contentItem: Text {
                text: highContrastBox.text
                color: settingsDialog.theme.pal.text
                font: highContrastBox.font
                leftPadding: highContrastBox.indicator.width + 8
            }
        }

        CheckBox {
            id: dyslexiaBox
            text: "Dyslexia-friendly spacing & font"
            checked: Boolean(settingsDialog.controller.dyslexiaFriendly)
            font.family: settingsDialog.theme.fontFamily
            contentItem: Text {
                text: dyslexiaBox.text
                color: settingsDialog.theme.pal.text
                font: dyslexiaBox.font
                leftPadding: dyslexiaBox.indicator.width + 8
            }
        }
    }

    footer: Rectangle {
        implicitHeight: 52
        color: settingsDialog.theme.glass(settingsDialog.theme.pal.glassElevated, 0.92)

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: settingsDialog.theme.pal.hairline
        }

        DialogButtonBox {
            anchors.fill: parent
            anchors.rightMargin: 12
            standardButtons: Dialog.Ok | Dialog.Cancel
            background: Item {}
            onAccepted: {
                settingsDialog.controller.themeName = paletteBox.currentText
                settingsDialog.theme.lightVariant = lightGlassBox.checked
                settingsDialog.controller.compactRows = compactBox.checked
                settingsDialog.controller.highContrast = highContrastBox.checked
                settingsDialog.controller.dyslexiaFriendly = dyslexiaBox.checked
                settingsDialog.controller.saveUiSettings()
            }
        }
    }
}