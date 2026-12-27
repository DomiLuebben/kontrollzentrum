import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// One clickable device or network entry.
Rectangle {
    id: entry

    property string iconName
    property string title
    property string subtitle
    property bool current: false
    property bool busy: false
    default property alias actions: extra.data

    signal clicked()

    Layout.fillWidth: true
    implicitHeight: Math.max(inner.implicitHeight + Kirigami.Units.smallSpacing * 2, Kirigami.Units.gridUnit * 2.6)
    radius: Kirigami.Units.gridUnit * 0.7
    color: Qt.alpha(Kirigami.Theme.textColor, area.containsMouse ? 0.12 : current ? 0.07 : 0)
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Kirigami.Theme.highlightColor
    Keys.onReturnPressed: entry.clicked()
    Keys.onEnterPressed: entry.clicked()
    Keys.onSpacePressed: entry.clicked()
    Accessible.role: Accessible.Button
    Accessible.name: title + " " + subtitle

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: entry.clicked()
    }

    RowLayout {
        id: inner
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            source: entry.iconName
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: entry.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.bold: entry.current
            }
            PC3.Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: entry.subtitle
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }
        }
        PC3.BusyIndicator {
            visible: entry.busy
            running: visible
            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
        }
        Row { id: extra }
        Kirigami.Icon {
            visible: entry.current && !entry.busy
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            source: "checkmark"
        }
    }
}
