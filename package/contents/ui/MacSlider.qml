import QtQuick
import org.kde.kirigami as Kirigami

// Fat pill slider with the icon inside the fill, as for Display and Sound in macOS.
Item {
    id: slider

    property string iconName
    property string tooltip
    property real value: 0
    readonly property bool pressed: drag.pressed

    signal moved(real ratio)
    signal iconClicked()

    implicitHeight: Kirigami.Units.gridUnit * 2.2
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: tooltip
    Accessible.description: Math.round(value * 100) + " %"
    opacity: enabled ? 1 : 0.5

    function step(delta) {
        slider.moved(Math.max(0, Math.min(1, value + delta)))
    }
    Keys.onLeftPressed: step(-0.05)
    Keys.onRightPressed: step(0.05)
    Keys.onDownPressed: step(-0.05)
    Keys.onUpPressed: step(0.05)

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
        border.width: slider.activeFocus ? 2 : 0
        border.color: Kirigami.Theme.highlightColor
        clip: true

        Rectangle {
            id: fill
            height: parent.height
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, slider.value)))
            radius: height / 2
            color: Kirigami.Theme.highlightColor
            Behavior on width { enabled: !slider.pressed; NumberAnimation { duration: 90 } }
        }
    }

    Kirigami.Icon {
        id: glyph
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round((slider.height - width) / 2)
        width: Kirigami.Units.iconSizes.smallMedium
        height: width
        source: slider.iconName
        isMask: true
        color: slider.value > 0.04 ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        preventStealing: true
        function update(x) { slider.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: mouse => {
            // A press on the icon mutes; anywhere else it jumps and drags.
            if (mouse.x < slider.height && slider.iconName !== "") { slider.iconClicked(); mouse.accepted = true; return }
            update(mouse.x)
        }
        onPositionChanged: mouse => { if (pressed && mouse.x >= 0) update(mouse.x) }
        onWheel: wheel => slider.step(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
    }
}
