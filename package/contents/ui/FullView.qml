import QtCore
import QtQuick
import QtQuick.Dialogs as QtDialogs
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kdeconnect as KDEConnect
import org.kde.kirigami as Kirigami

Item {
    id: fullView

    required property var backend
    required property var plasmoidItem

    readonly property real screenHeight: Screen.desktopAvailableHeight > 0
        ? Screen.desktopAvailableHeight
        : (Screen.height > 0 ? Screen.height : Kirigami.Units.gridUnit * 60)
    readonly property real maxPopupHeight: Math.max(
        Kirigami.Units.gridUnit * 30,
        fullView.screenHeight - Kirigami.Units.gridUnit * 6
    )
    readonly property real targetHeight: Math.min(
        fullView.maxPopupHeight,
        Math.max(Kirigami.Units.gridUnit * 20, Math.ceil(stack.currentItem?.desiredHeight ?? Kirigami.Units.gridUnit * 30))
    )

    Layout.minimumWidth: Kirigami.Units.gridUnit * 21
    Layout.preferredWidth: Layout.minimumWidth
    Layout.minimumHeight: fullView.targetHeight
    Layout.preferredHeight: fullView.targetHeight
    Layout.maximumHeight: fullView.targetHeight

    function openPage(name) {
        stack.push(Qt.resolvedUrl(name + "Page.qml"), { backend: fullView.backend, view: fullView })
    }

    function closePage() {
        stack.pop()
    }

    // Session actions can take a while (apps may block logout), so close right away
    // to show that the click registered.
    function close() {
        fullView.plasmoidItem.expanded = false
    }

    function openSettings(module) {
        launcher.open(module)
        close()
    }

    property string pendingShareDeviceId: ""

    function openShareFileDialog(deviceId, deviceName) {
        pendingShareDeviceId = deviceId
        shareFileDialog.title = "Datei(en) an " + (deviceName || "Gerät") + " senden"
        shareFileDialog.open()
    }

    QtDialogs.FileDialog {
        id: shareFileDialog
        currentFolder: StandardPaths.standardLocations(StandardPaths.HomeLocation)[0]
        modality: Qt.NonModal
        fileMode: QtDialogs.FileDialog.OpenFiles
        onAccepted: {
            if (fullView.pendingShareDeviceId !== "" && selectedFiles.length > 0) {
                KDEConnect.ShareDbusInterfaceFactory.create(fullView.pendingShareDeviceId)
                    .shareUrls(selectedFiles.map(u => u.toString()))
            }
            fullView.pendingShareDeviceId = ""
        }
        onRejected: fullView.pendingShareDeviceId = ""
    }

    SettingsLauncher { id: launcher }

    QQC2.StackView {
        id: stack
        anchors.fill: parent
        clip: true
        initialItem: Overview { backend: fullView.backend; view: fullView }
    }

    // Pick up changes made elsewhere while the popup was closed.
    function refresh() {
        backend.refreshNightLight()
        backend.markNotificationsRead()
        backend.refreshDoNotDisturb()
    }

    // On the first opening this view may be created after the popup has expanded.
    Component.onCompleted: if (plasmoidItem.expanded) refresh()

    // Always start on the overview when the popup is opened again.
    Connections {
        target: fullView.plasmoidItem
        function onExpandedChanged() {
            if (fullView.plasmoidItem.expanded) {
                fullView.refresh()
            } else {
                fullView.backend.markNotificationsRead()
                stack.pop(null, QQC2.StackView.Immediate)
            }
        }
    }
}
