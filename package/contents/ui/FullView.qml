import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Item {
    id: fullView

    required property var backend
    required property var plasmoidItem

    Layout.minimumWidth: Kirigami.Units.gridUnit * 21
    Layout.preferredWidth: Layout.minimumWidth
    Layout.minimumHeight: Kirigami.Units.gridUnit * 20
    Layout.maximumHeight: Kirigami.Units.gridUnit * 44
    Layout.preferredHeight: Math.min(Layout.maximumHeight,
        Math.max(Layout.minimumHeight, stack.currentItem?.desiredHeight ?? Kirigami.Units.gridUnit * 30))

    function openPage(name) {
        stack.push(Qt.resolvedUrl(name + "Page.qml"), { backend: fullView.backend, view: fullView })
    }

    function closePage() {
        stack.pop()
    }

    function openSettings(module) {
        launcher.open(module)
        fullView.plasmoidItem.expanded = false
    }

    SettingsLauncher { id: launcher }

    QQC2.StackView {
        id: stack
        anchors.fill: parent
        clip: true
        initialItem: Overview { backend: fullView.backend; view: fullView }
    }

    // Always start on the overview when the popup is opened again.
    Connections {
        target: fullView.plasmoidItem
        function onExpandedChanged() {
            if (fullView.plasmoidItem.expanded) {
                fullView.backend.refreshNightLight()
                fullView.backend.markNotificationsRead()
                fullView.backend.now = new Date()
            } else {
                fullView.backend.markNotificationsRead()
                stack.pop(null, QQC2.StackView.Immediate)
            }
        }
    }
}
