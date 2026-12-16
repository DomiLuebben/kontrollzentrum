import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// GNOME-like pill: the round icon toggles, the rest opens the detail page.
Rectangle {
    id: tile

    property string title
    property string subtitle
    property string iconName
    // Small symbol in the corner of the icon, such as the VPN lock.
    property string badgeName
    property bool active: false
    property bool hasPage: false

    signal toggled()
    signal opened()

    Layout.fillWidth: true
    implicitHeight: Kirigami.Units.gridUnit * 3.2
    radius: height / 2
    color: Qt.alpha(Kirigami.Theme.textColor, body.containsMouse ? 0.14 : 0.08)
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Kirigami.Theme.highlightColor
    Keys.onSpacePressed: tile.toggled()
    Keys.onReturnPressed: tile.opened()
    Accessible.role: Accessible.Button
    Accessible.name: title + ", " + subtitle

    MouseArea {
        id: body
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.opened()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 1.5
        spacing: Kirigami.Units.smallSpacing * 1.5

        Rectangle {
            Layout.preferredWidth: tile.height - Kirigami.Units.smallSpacing * 3
            Layout.preferredHeight: Layout.preferredWidth
            radius: width / 2
            color: tile.active ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.12)

            Kirigami.Icon {
                anchors.centerIn: parent
                width: Kirigami.Units.iconSizes.smallMedium
                height: width
                source: tile.iconName
                isMask: true
                color: tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }
            LockBadge {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: parent.width * 0.46
                iconName: tile.badgeName
            }
            MouseArea {
                anchors.fill: parent
                onClicked: tile.toggled()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: tile.title
                elide: Text.ElideRight
                font.bold: true
            }
            PC3.Label {
                Layout.fillWidth: true
                text: tile.subtitle
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }
        }

        Kirigami.Icon {
            visible: tile.hasPage
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            Layout.rightMargin: Kirigami.Units.smallSpacing
            source: "go-next-symbolic"
        }
    }
}
