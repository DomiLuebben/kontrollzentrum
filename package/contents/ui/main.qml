pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.icon: "configure"
    toolTipMainText: "Kontrollzentrum"
    toolTipSubText: systemBackend.vpnName !== ""
        ? systemBackend.networkSummary + "\nVPN: " + systemBackend.vpnName : systemBackend.networkSummary
    switchWidth: Kirigami.Units.gridUnit * 16
    switchHeight: Kirigami.Units.gridUnit * 16

    Backend { id: systemBackend }

    compactRepresentation: MouseArea {
        property bool wasExpanded: false
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded
        // Scrolling over the panel icon changes the output volume, like in GNOME.
        // Touchpads send many small deltas, so add them up to one step per notch (120 units).
        property real wheelRemainder: 0
        onWheel: wheel => {
            wheelRemainder += wheel.angleDelta.y
            const steps = Math.trunc(wheelRemainder / 120)
            if (steps !== 0) {
                wheelRemainder -= steps * 120
                systemBackend.stepVolume(steps)
            }
        }

        Kirigami.Icon {
            anchors.fill: parent
            source: Qt.resolvedUrl("../icons/control-center-symbolic.svg")
            isMask: true
            color: Kirigami.Theme.textColor
        }

        LockBadge {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: Math.round(Math.min(parent.width, parent.height) * 0.55)
            iconName: systemBackend.vpnActive ? "object-locked" : ""
        }

        // Dot for notifications that arrived since the panel was last open.
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            width: Math.round(Math.min(parent.width, parent.height) * 0.3)
            height: width
            radius: width / 2
            color: Kirigami.Theme.highlightColor
            visible: systemBackend.unreadCount > 0 && !root.expanded
        }
    }

    fullRepresentation: FullView {
        backend: systemBackend
        plasmoidItem: root
    }
}
