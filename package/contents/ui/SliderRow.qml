import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// Slider with a caption above it and an optional arrow to the device list.
ColumnLayout {
    id: row

    property string title
    property string iconName
    property string tooltip
    property real value: 0
    property bool showArrow: false
    // The icon is a button (mute). Without it the whole track sets the value.
    property bool iconToggles: true
    property bool iconMask: true
    // While dragging, show the position the user sets, not the one the system reports back.
    readonly property real shown: slider.pressed ? pending : value
    property real pending: 0

    signal moved(real ratio)
    signal iconClicked()
    signal arrowClicked()

    spacing: 2

    RowLayout {
        Layout.fillWidth: true
        visible: row.title !== ""
        PC3.Label {
            Layout.fillWidth: true
            text: row.title
            font.weight: Font.DemiBold
        }
        PC3.Label {
            text: Math.round(row.shown * 100) + " %"
            opacity: 0.65
            font: Kirigami.Theme.smallFont
        }
    }
    RowLayout {
        Layout.fillWidth: true
        MacSlider {
            id: slider
            Layout.fillWidth: true
            iconName: row.iconName
            iconToggles: row.iconToggles
            iconMask: row.iconMask
            tooltip: row.tooltip || row.title
            value: row.shown
            onMoved: ratio => { row.pending = ratio; row.moved(ratio) }
            onIconClicked: row.iconClicked()
        }
        PC3.ToolButton {
            visible: row.showArrow
            icon.name: "go-next-symbolic"
            Accessible.name: "Geräte anzeigen"
            onClicked: row.arrowClicked()
        }
    }
}
