pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.private.volume

DetailPage {
    id: page

    title: "Audio"
    settingsModule: "kcm_pulseaudio"

    // PulseAudio reports an out-of-range index when no port is active.
    function portSubtitle(ports, active) {
        return active >= 0 && active < ports.length ? (ports[active]?.description ?? "") : ""
    }

    component DeviceList: ColumnLayout {
        id: devices

        property var deviceModel
        property var defaultDevice
        property string fallbackIcon
        property string mutedIcon: "audio-volume-muted"

        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        SliderRow {
            Layout.fillWidth: true
            visible: !!devices.defaultDevice
            iconName: devices.defaultDevice && devices.defaultDevice.muted ? devices.mutedIcon : devices.fallbackIcon
            tooltip: "Stummschalten"
            value: devices.defaultDevice ? devices.defaultDevice.volume / page.backend.normalVolume : 0
            onIconClicked: devices.defaultDevice.muted = !devices.defaultDevice.muted
            onMoved: ratio => page.backend.setVolume(devices.defaultDevice, ratio)
        }

        Repeater {
            model: PulseObjectFilterModel {
                filterOutInactiveDevices: true
                sourceModel: devices.deviceModel
            }
            delegate: ColumnLayout {
                id: device

                required property var model
                readonly property var pulse: model.PulseObject

                Layout.fillWidth: true
                spacing: 0

                ListRow {
                    iconName: device.model.IconName || devices.fallbackIcon
                    title: device.model.Description
                    subtitle: page.portSubtitle(device.pulse.ports, device.pulse.activePortIndex)
                    current: device.pulse.default
                    onClicked: device.pulse.default = true
                }
                // Cards with several connectors (speakers, headphones) list them below.
                Repeater {
                    model: device.pulse.default && device.pulse.ports.length > 1 ? device.pulse.ports : []
                    delegate: PC3.RadioButton {
                        required property var modelData
                        required property int index
                        Layout.leftMargin: Kirigami.Units.gridUnit * 2
                        text: modelData.description
                        checked: device.pulse.activePortIndex === index
                        onClicked: device.pulse.activePortIndex = index
                    }
                }
            }
        }
    }

    SectionLabel { text: "Ausgabe" }
    DeviceList {
        deviceModel: SinkModel {}
        defaultDevice: page.backend.sink
        fallbackIcon: "audio-volume-high"
    }

    SectionLabel { text: "Eingabe" }
    DeviceList {
        deviceModel: SourceModel {}
        defaultDevice: page.backend.source
        fallbackIcon: "audio-input-microphone"
        mutedIcon: "microphone-sensitivity-muted-symbolic"
    }

    SectionLabel {
        text: "Anwendungen"
        visible: streams.count > 0
    }
    Repeater {
        id: streams
        model: PulseObjectFilterModel {
            filters: [{ role: "VirtualStream", value: false }]
            sourceModel: SinkInputModel {}
        }
        delegate: ColumnLayout {
            id: stream

            required property var model
            readonly property var pulse: model.PulseObject

            Layout.fillWidth: true
            spacing: 0

            PC3.Label {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                text: stream.pulse.client ? stream.pulse.client.name : stream.model.Name
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
            SliderRow {
                Layout.fillWidth: true
                enabled: (stream.model.HasVolume ?? true) && (stream.model.VolumeWritable ?? true)
                iconName: stream.model.Muted ? "audio-volume-muted" : (stream.model.IconName || "audio-volume-high")
                iconMask: Boolean(stream.model.Muted) || !stream.model.IconName
                tooltip: "Stummschalten"
                value: stream.model.Volume / page.backend.normalVolume
                onIconClicked: stream.model.Muted = !stream.model.Muted
                onMoved: ratio => page.backend.setVolume(stream.pulse, ratio)
            }
        }
    }
}
