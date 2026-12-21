import QtQuick
import org.kde.kirigami as Kirigami

// Frosted macOS-style card: soft fill, large corner radius, hairline edge.
Rectangle {
    radius: Kirigami.Units.gridUnit * 0.9
    color: Qt.alpha(Kirigami.Theme.textColor, 0.07)
    border.width: 1
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
}
