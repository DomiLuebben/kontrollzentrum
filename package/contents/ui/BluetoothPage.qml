pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

DetailPage {
    id: page

    title: "Bluetooth"
    settingsModule: "kcm_bluetooth"
    showSwitch: backend.bluetoothAvailable
    switchChecked: backend.bluetoothEnabled
    onSwitchToggled: checked => backend.setBluetoothEnabled(checked)

    readonly property var adapter: backend.bluetoothAdapter
    readonly property bool scanning: !!adapter && adapter.discovering
    property bool startedScan: false
    property var busy: ({})
    property string errorText: ""

    readonly property var paired: backend.bluetooth.devices.filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    // Unnamed beacons only clutter the list, so they are left out.
    readonly property var found: backend.bluetooth.devices.filter(d => !d.paired && d.remoteName !== "")

    function setBusy(ubi, state) {
        const copy = Object.assign({}, busy)
        if (state) copy[ubi] = true
        else delete copy[ubi]
        busy = copy
    }

    // Runs one asynchronous BlueZ call and reports failures.
    function run(device, call, next) {
        const ubi = device.ubi
        const name = device.name
        setBusy(ubi, true)
        errorText = ""
        call.finished.connect(result => {
            if (result.error) {
                setBusy(ubi, false)
                errorText = name + ": " + result.errorText
            } else if (next) {
                next()
            } else {
                setBusy(ubi, false)
            }
        })
    }

    function toggleConnection(device) {
        run(device, device.connected ? device.disconnectFromDevice() : device.connectToDevice())
    }

    function pair(device) {
        stopScan()
        run(device, device.pair(), () => {
            device.trusted = true
            run(device, device.connectToDevice())
        })
    }

    function startScan() {
        if (adapter && !adapter.discovering) {
            startedScan = true
            adapter.startDiscovery()
        }
    }

    function stopScan() {
        if (adapter && adapter.discovering) adapter.stopDiscovery()
        startedScan = false
    }

    Component.onDestruction: if (startedScan) stopScan()

    PC3.Label {
        Layout.fillWidth: true
        visible: page.errorText !== ""
        text: page.errorText
        textFormat: Text.PlainText
        color: Kirigami.Theme.negativeTextColor
        wrapMode: Text.WordWrap
    }

    SectionLabel {
        text: page.backend.bluetoothEnabled ? "Gekoppelte Geräte" : "Bluetooth ist ausgeschaltet"
    }

    Repeater {
        model: page.backend.bluetoothEnabled ? page.paired : []
        delegate: ListRow {
            required property var modelData
            iconName: modelData.icon || "network-bluetooth"
            title: modelData.name
            subtitle: (modelData.connected ? "Verbunden, klicken zum Trennen" : "Nicht verbunden")
                + (modelData.battery ? " · Akku " + modelData.battery.percentage + " %" : "")
            current: modelData.connected
            busy: !!page.busy[modelData.ubi]
            onClicked: if (!busy) page.toggleConnection(modelData)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: page.backend.bluetoothEnabled
        SectionLabel {
            Layout.fillWidth: true
            text: "Neue Geräte"
        }
        PC3.BusyIndicator {
            visible: page.scanning
            running: visible
            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
        }
        PC3.Button {
            text: page.scanning ? "Suche beenden" : "Suchen"
            icon.name: "view-refresh"
            onClicked: page.scanning ? page.stopScan() : page.startScan()
        }
    }

    Repeater {
        model: page.backend.bluetoothEnabled ? page.found : []
        delegate: ListRow {
            required property var modelData
            iconName: modelData.icon || "network-bluetooth"
            title: modelData.name
            subtitle: "Klicken zum Koppeln"
            busy: !!page.busy[modelData.ubi]
            onClicked: if (!busy) page.pair(modelData)
        }
    }

    // Stop scanning when the popup closes.
    Connections {
        target: page.view.plasmoidItem
        function onExpandedChanged() {
            if (!page.view.plasmoidItem.expanded && page.startedScan) page.stopScan()
        }
    }
}
