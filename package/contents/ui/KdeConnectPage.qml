import QtQuick
import QtQuick.Layouts
import org.kde.kdeconnect as KDEConnect
import org.kde.plasma.components as PC3

DetailPage {
    id: page

    title: "KDE Connect"
    settingsModule: ""
    onSettingsRequested: {
        KDEConnect.OpenConfig.openConfiguration()
        page.view.plasmoidItem.expanded = false
    }

    SectionLabel {
        text: page.backend.kdeConnectPairedCount > 0 ? "Gekoppelte Geräte" : "Keine gekoppelten Geräte"
    }

    PC3.Label {
        Layout.fillWidth: true
        visible: page.backend.kdeConnectPairedCount === 0
        text: "Kopple ein Gerät über die KDE-Connect-Einstellungen, um Akku, Benachrichtigungen und Aktionen hier zu nutzen."
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        opacity: 0.7
    }

    Repeater {
        model: page.backend.kdeConnectPairedModel
        delegate: ListRow {
            id: row
            required property var model
            readonly property string deviceId: model.deviceId
            readonly property KDEConnect.DeviceDbusInterface device: KDEConnect.DeviceDbusInterfaceFactory.create(deviceId)
            readonly property bool reachable: !!device && device.isReachable

            readonly property KDEConnect.PluginChecker batteryChecker: KDEConnect.PluginChecker {
                pluginName: "battery"
                device: row.device
            }
            readonly property KDEConnect.BatteryDbusInterface batteryIface: batteryChecker.available
                ? KDEConnect.DeviceBatteryDbusInterfaceFactory.create(row.deviceId) : null

            readonly property KDEConnect.PluginChecker findMyPhoneChecker: KDEConnect.PluginChecker {
                pluginName: "findmyphone"
                device: row.device
            }
            readonly property KDEConnect.PluginChecker clipboardChecker: KDEConnect.PluginChecker {
                pluginName: "clipboard"
                device: row.device
            }
            readonly property KDEConnect.PluginChecker sftpChecker: KDEConnect.PluginChecker {
                pluginName: "sftp"
                device: row.device
            }
            readonly property KDEConnect.PluginChecker smsChecker: KDEConnect.PluginChecker {
                pluginName: "sms"
                device: row.device
            }

            iconName: model.iconName || "smartphone"
            title: model.name || model.display || ""
            subtitle: {
                let text = reachable ? "Verbunden" : "Nicht erreichbar"
                if (reachable && batteryIface && batteryIface.charge >= 0) {
                    text += " · Akku " + batteryIface.charge + " %" + (batteryIface.isCharging ? " (lädt)" : "")
                }
                return text
            }
            current: reachable
            onClicked: {
                KDEConnect.OpenConfig.openConfiguration(row.deviceId, "")
                page.view.plasmoidItem.expanded = false
            }

            RoundButton {
                visible: row.reachable && row.findMyPhoneChecker.available
                iconName: "preferences-desktop-notification-bell"
                tooltip: "Gerät klingeln lassen"
                onClicked: KDEConnect.FindMyPhoneDbusInterfaceFactory.create(row.deviceId).ring()
            }
            RoundButton {
                visible: row.reachable && row.clipboardChecker.available
                iconName: "edit-paste"
                tooltip: "Zwischenablage senden"
                onClicked: KDEConnect.ClipboardDbusInterfaceFactory.create(row.deviceId).sendClipboard()
            }
            RoundButton {
                visible: row.reachable && row.smsChecker.available
                iconName: "mail-message"
                tooltip: "SMS öffnen"
                onClicked: {
                    KDEConnect.SmsDbusInterfaceFactory.create(row.deviceId).launchApp()
                    page.view.plasmoidItem.expanded = false
                }
            }
            RoundButton {
                visible: row.reachable && row.sftpChecker.available
                iconName: "folder-remote"
                tooltip: "Dateien durchsuchen"
                onClicked: {
                    KDEConnect.SftpDbusInterfaceFactory.create(row.deviceId).startBrowsing()
                    page.view.plasmoidItem.expanded = false
                }
            }
        }
    }
}
