import QtQuick
import org.kde.kirigami as Kirigami

// Round icon button as in the macOS Control Center: accent when on, gray when off.
Rectangle {
    id: circle

    property string iconName
    property bool active: false
    property string badgeName
    property real iconScale: 0.5

    signal clicked()

    implicitWidth: Kirigami.Units.gridUnit * 2.2
    implicitHeight: implicitWidth
    radius: width / 2
    color: active ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, area.containsMouse ? 0.22 : 0.14)
    Behavior on color { ColorAnimation { duration: 120 } }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.round(parent.width * circle.iconScale)
        height: width
        // Colored icon from the icon theme; the symbolic name is only the fallback
        source: String(circle.iconName).replace(/-symbolic$/, "")
        fallback: circle.iconName
    }
    LockBadge {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: parent.width * 0.46
        iconName: circle.badgeName
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: circle.clicked()
    }
}
