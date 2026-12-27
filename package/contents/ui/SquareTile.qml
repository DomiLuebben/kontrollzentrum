import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// Compact tile with a round icon and a caption beneath, like Focus or Keep Awake in macOS.
Card {
    id: tile

    property string title
    property string subtitle
    property string iconName
    property bool active: false
    // Wide tiles put the text beside the icon instead of beneath it.
    property bool wide: false

    signal toggled()

    Layout.fillWidth: true
    Layout.fillHeight: true
    implicitHeight: Kirigami.Units.gridUnit * 4
    color: Qt.alpha(Kirigami.Theme.textColor, area.containsMouse ? 0.12 : 0.07)
    activeFocusOnTab: true
    border.color: activeFocus ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.06)
    border.width: activeFocus ? 2 : 1
    Keys.onSpacePressed: tile.toggled()
    Keys.onReturnPressed: tile.toggled()
    Keys.onEnterPressed: tile.toggled()
    Accessible.role: Accessible.CheckBox
    Accessible.checked: active
    Accessible.name: title + ", " + subtitle

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.toggled()
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 1.5
        flow: tile.wide ? GridLayout.LeftToRight : GridLayout.TopToBottom
        rowSpacing: 2
        columnSpacing: Kirigami.Units.smallSpacing * 1.5

        CircleIcon {
            Layout.alignment: tile.wide ? Qt.AlignVCenter : (Qt.AlignHCenter | Qt.AlignBottom)
            Layout.preferredWidth: Kirigami.Units.gridUnit * (tile.wide ? 2.2 : 1.9)
            Layout.preferredHeight: Layout.preferredWidth
            iconName: tile.iconName
            active: tile.active
            onClicked: tile.toggled()
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: tile.wide ? Qt.AlignVCenter : (Qt.AlignHCenter | Qt.AlignTop)
            spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: tile.title
                horizontalAlignment: tile.wide ? Text.AlignLeft : Text.AlignHCenter
                elide: Text.ElideRight
                font.family: (tile.wide ? Kirigami.Theme.defaultFont : Kirigami.Theme.smallFont).family
                font.pointSize: (tile.wide ? Kirigami.Theme.defaultFont : Kirigami.Theme.smallFont).pointSize
                font.weight: Font.DemiBold
            }
            PC3.Label {
                Layout.fillWidth: true
                visible: tile.wide
                text: tile.subtitle
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.65
            }
        }
    }
}
