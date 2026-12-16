import QtQuick
import org.kde.plasma.components as PC3

PC3.ToolButton {
    property string iconName
    property string tooltip

    icon.name: iconName
    Accessible.name: tooltip
    PC3.ToolTip.text: tooltip
    PC3.ToolTip.visible: hovered
    PC3.ToolTip.delay: 500
}
