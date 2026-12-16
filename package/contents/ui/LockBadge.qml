import QtQuick
import org.kde.kirigami as Kirigami

// Round badge on top of another icon; hidden while there is nothing to show.
Rectangle {
    property string iconName

    height: width
    radius: width / 2
    visible: iconName !== ""
    color: Kirigami.Theme.backgroundColor

    Kirigami.Icon {
        anchors.fill: parent
        anchors.margins: parent.width * 0.12
        source: parent.iconName
        isMask: true
        color: Kirigami.Theme.textColor
    }
}
