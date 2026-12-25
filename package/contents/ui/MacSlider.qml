import QtQuick
import org.kde.kirigami as Kirigami

// Fat pill slider with the icon inside the fill, as for Display and Sound in macOS.
Item {
    id: slider

    property string iconName
    property string tooltip
    property real value: 0
    property bool iconToggles: true
    property bool iconMask: true
    // True only while the value is being dragged, not while the icon is held.
    readonly property bool pressed: drag.dragging

    signal moved(real ratio)
    signal iconClicked()

    implicitHeight: Kirigami.Units.gridUnit * 2.2
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: tooltip
    Accessible.description: Math.round(value * 100) + " %"
    opacity: enabled ? 1 : 0.5

    function step(delta) {
        // A value above 100 % set elsewhere may be lowered but not raised.
        if (delta > 0 && value >= 1) return
        slider.moved(Math.max(0, delta > 0 ? Math.min(1, value + delta) : value + delta))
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
        isMask: slider.iconMask
        color: slider.iconMask ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        preventStealing: true
        property bool dragging: false
        property real wheelRest: 0
        function update(x) { slider.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: mouse => {
            // A press on the icon mutes; anywhere else it jumps and drags.
            if (slider.iconToggles && slider.iconName !== "" && mouse.x < slider.height) {
                slider.iconClicked()
                return
            }
            // Order matters: the first value must reach the owner before it
            // starts showing the pending one.
            update(mouse.x)
            dragging = true
        }
        onReleased: dragging = false
        onCanceled: dragging = false
        onPositionChanged: mouse => { if (dragging) update(mouse.x) }
        onWheel: wheel => {
            // Touchpads send many small deltas; 120 is one notch.
            wheelRest += wheel.angleDelta.y
            const notches = Math.trunc(wheelRest / 120)
            if (notches === 0) return
            wheelRest -= notches * 120
            slider.step(notches * 0.05)
        }
    }
}
