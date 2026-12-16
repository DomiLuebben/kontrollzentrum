import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

RowLayout {
    id: row

    property string iconName
    property string tooltip
    property real value: 0
    property bool showArrow: false

    signal moved(real ratio)
    signal iconClicked()
    signal arrowClicked()

    RoundButton {
        iconName: row.iconName
        tooltip: row.tooltip
        onClicked: row.iconClicked()
    }
    PC3.Slider {
        id: slider
        Layout.fillWidth: true
        from: 0
        to: 1
        stepSize: 0.01
        onMoved: row.moved(value)
    }
    // Follow the system value, but do not fight the user while dragging.
    Binding {
        target: slider
        property: "value"
        value: row.value
        when: !slider.pressed
        restoreMode: Binding.RestoreNone
    }
    PC3.Label {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 2.4
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.value * 100) + " %"
    }
    PC3.ToolButton {
        opacity: row.showArrow ? 1 : 0
        enabled: row.showArrow
        icon.name: "go-next-symbolic"
        Accessible.name: "Geräte anzeigen"
        onClicked: row.arrowClicked()
    }
}
