import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: creditsDialog
    title: "Credits"
    modal: true
    standardButtons: Dialog.Ok

    required property var controller
    required property var theme

    width: 420

    background: Rectangle {
        radius: 14
        color: creditsDialog.theme.glass(creditsDialog.theme.pal.glassSurface, 0.90)
        border.color: creditsDialog.theme.pal.hairline
        border.width: creditsDialog.controller.highContrast ? 2 : 1
    }

    header: Rectangle {
        implicitHeight: 46
        radius: 14
        color: creditsDialog.theme.glass(creditsDialog.theme.pal.glassElevated, 0.95)

        Label {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 16
            text: creditsDialog.title
            color: creditsDialog.theme.pal.text
            font.family: creditsDialog.theme.fontFamily
            font.bold: true
            font.pixelSize: creditsDialog.theme.fontSize + 2
        }
    }

    contentItem: ColumnLayout {
        spacing: 8

        Label {
            text: "Steam Auto-Proton Manager"
            color: creditsDialog.theme.pal.text
            font.family: creditsDialog.theme.fontFamily
            font.bold: true
            font.pixelSize: creditsDialog.theme.fontSize + 2
        }
        Label {
            text: "Rust + Qt/QML compatibility manager & watcher."
            color: creditsDialog.theme.pal.muted
            font.family: creditsDialog.theme.fontFamily
            font.pixelSize: creditsDialog.theme.fontSize
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    footer: Rectangle {
        implicitHeight: 52
        color: creditsDialog.theme.glass(creditsDialog.theme.pal.glassElevated, 0.92)

        DialogButtonBox {
            anchors.fill: parent
            anchors.rightMargin: 12
            standardButtons: Dialog.Ok
            background: Item {}
        }
    }
}