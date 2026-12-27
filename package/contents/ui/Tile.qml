import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// One line inside a card: round toggle on the left, title and state, chevron when there is a page.
// The circle toggles, the rest of the line opens the page (or toggles when there is none).
Item {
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
    implicitHeight: Kirigami.Units.gridUnit * 3
    activeFocusOnTab: true
    Keys.onSpacePressed: tile.toggled()
    Keys.onReturnPressed: tile.opened()
    Keys.onEnterPressed: tile.opened()
    Accessible.role: Accessible.Button
    Accessible.name: title + ", " + subtitle

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Kirigami.Units.gridUnit * 0.7
        color: Qt.alpha(Kirigami.Theme.textColor, body.containsMouse ? 0.08 : 0)
        border.width: tile.activeFocus ? 2 : 0
        border.color: Kirigami.Theme.highlightColor
    }

    MouseArea {
        id: body
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.opened()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing * 1.5
        anchors.rightMargin: Kirigami.Units.smallSpacing * 1.5
        spacing: Kirigami.Units.smallSpacing * 1.5

        CircleIcon {
            Layout.alignment: Qt.AlignVCenter
            iconName: tile.iconName
            badgeName: tile.badgeName
            active: tile.active
            onClicked: tile.toggled()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: tile.title
                elide: Text.ElideRight
                font.weight: Font.DemiBold
            }
            PC3.Label {
                Layout.fillWidth: true
                text: tile.subtitle
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.65
            }
        }
        Kirigami.Icon {
            visible: tile.hasPage
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            source: "go-next-symbolic"
            opacity: 0.55
        }
    }
}
