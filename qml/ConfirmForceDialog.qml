import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: confirmForceDialog
    title: "Confirm Force Re-Map"
    modal: true
    standardButtons: Dialog.Yes | Dialog.Cancel

    required property var controller
    required property var theme

    width: 440

    background: Rectangle {
        radius: 14
        color: confirmForceDialog.theme.glass(confirmForceDialog.theme.pal.glassSurface, 0.92)
        border.color: confirmForceDialog.theme.pal.railErr
        border.width: confirmForceDialog.controller.highContrast ? 2 : 1
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 4
            color: confirmForceDialog.theme.pal.railErr
        }
    }

    header: Rectangle {
        implicitHeight: 46
        color: confirmForceDialog.theme.glass(confirmForceDialog.theme.pal.glassElevated, 0.95)

        Label {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 18
            text: confirmForceDialog.title
            color: confirmForceDialog.theme.pal.railErr
            font.family: confirmForceDialog.theme.fontFamily
            font.bold: true
            font.pixelSize: confirmForceDialog.theme.fontSize + 2
        }
    }

    contentItem: Label {
        text: "Re-evaluate and re-apply Proton mappings across discovered apps, respecting current skip rules?"
        color: confirmForceDialog.theme.pal.text
        font.family: confirmForceDialog.theme.fontFamily
        font.pixelSize: confirmForceDialog.theme.fontSize
        wrapMode: Text.WordWrap
    }

    footer: Rectangle {
        implicitHeight: 52
        color: confirmForceDialog.theme.glass(confirmForceDialog.theme.pal.glassElevated, 0.92)

        DialogButtonBox {
            anchors.fill: parent
            anchors.rightMargin: 12
            standardButtons: Dialog.Yes | Dialog.Cancel
            background: Item {}
            onAccepted: confirmForceDialog.controller.forceRemap(true)
        }
    }
}