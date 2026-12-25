pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kdeconnect as KDEConnect
import org.kde.kirigami as Kirigami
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
        text: "Kopple ein Gerät über die KDE-Connect-Einstellungen, um Akku, Mobilfunknetz, Dateiübertragung und Benachrichtigungen hier zu nutzen."
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        opacity: 0.7
    }

    Repeater {
        model: page.backend.kdeConnectPairedModel
        delegate: Rectangle {
            id: card
            required property var model
            readonly property string deviceId: model.deviceId
            readonly property KDEConnect.DeviceDbusInterface device: KDEConnect.DeviceDbusInterfaceFactory.create(deviceId)
            readonly property bool reachable: !!device && device.isReachable

            readonly property KDEConnect.PluginChecker batteryChecker: KDEConnect.PluginChecker {
                pluginName: "battery"
                device: card.device
            }
            readonly property KDEConnect.BatteryDbusInterface batteryIface: batteryChecker.available
                ? KDEConnect.DeviceBatteryDbusInterfaceFactory.create(card.deviceId) : null

            readonly property KDEConnect.PluginChecker connectivityChecker: KDEConnect.PluginChecker {
                pluginName: "connectivity_report"
                device: card.device
            }
            readonly property KDEConnect.ConnectivityReportDbusInterface connectivityIface: connectivityChecker.available
                ? KDEConnect.DeviceConnectivityReportDbusInterfaceFactory.create(card.deviceId) : null

            readonly property KDEConnect.PluginChecker shareChecker: KDEConnect.PluginChecker {
                pluginName: "share"
                device: card.device
            }
            readonly property KDEConnect.ShareDbusInterface shareIface: shareChecker.available
                ? KDEConnect.ShareDbusInterfaceFactory.create(card.deviceId) : null

            readonly property KDEConnect.PluginChecker findMyPhoneChecker: KDEConnect.PluginChecker {
                pluginName: "findmyphone"
                device: card.device
            }
            readonly property KDEConnect.PluginChecker clipboardChecker: KDEConnect.PluginChecker {
                pluginName: "clipboard"
                device: card.device
            }
            readonly property KDEConnect.PluginChecker sftpChecker: KDEConnect.PluginChecker {
                pluginName: "sftp"
                device: card.device
            }
            readonly property KDEConnect.PluginChecker smsChecker: KDEConnect.PluginChecker {
                pluginName: "sms"
                device: card.device
            }
            readonly property KDEConnect.PluginChecker notificationsChecker: KDEConnect.PluginChecker {
                pluginName: "notifications"
                device: card.device
            }

            readonly property bool hasBatteryInfo: reachable && !!batteryIface && batteryIface.charge >= 0
            readonly property bool hasConnectivityInfo: reachable && connectivityChecker.available && !!connectivityIface

            readonly property string cellularText: {
                if (!connectivityIface) return ""
                const netType = connectivityIface.cellularNetworkType || ""
                const strength = connectivityIface.cellularNetworkStrength
                if (strength >= 0 && netType !== "") return netType + " (" + strength + "/4)"
                if (netType !== "") return netType
                if (strength >= 0) return "Signal " + strength + "/4"
                return "Kein Signal"
            }

            Layout.fillWidth: true
            implicitHeight: cardColumn.implicitHeight + Kirigami.Units.largeSpacing * 2
            radius: Kirigami.Units.gridUnit / 2
            color: Qt.alpha(Kirigami.Theme.textColor, dropArea.containsDrag ? 0.16 : reachable ? 0.08 : 0.04)
            border.width: dropArea.containsDrag ? 2 : 0
            border.color: Kirigami.Theme.highlightColor

            DropArea {
                id: dropArea
                anchors.fill: parent
                enabled: card.reachable && card.shareChecker.available
                onDropped: drop => {
                    if (drop.hasUrls && card.shareIface) {
                        const urls = Array.from(new Set(drop.urls.map(u => u.toString())))
                        if (urls.length > 0) {
                            card.shareIface.shareUrls(urls)
                        }
                    }
                    drop.accepted = true
                }
            }

            ColumnLayout {
                id: cardColumn
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing

                // Device header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        source: card.model.iconName || "smartphone"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PC3.Label {
                            Layout.fillWidth: true
                            text: card.model.name || card.model.display || ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.bold: true
                        }
                        PC3.Label {
                            Layout.fillWidth: true
                            text: card.reachable ? "Verbunden" : "Nicht erreichbar"
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                        }
                    }

                    RoundButton {
                        iconName: "configure"
                        tooltip: "Geräteeinstellungen öffnen"
                        onClicked: {
                            KDEConnect.OpenConfig.openConfiguration(card.deviceId, "")
                            page.view.plasmoidItem.expanded = false
                        }
                    }
                }

                // Battery & cellular status row
                RowLayout {
                    Layout.fillWidth: true
                    visible: card.hasBatteryInfo || card.hasConnectivityInfo
                    spacing: Kirigami.Units.largeSpacing

                    RowLayout {
                        visible: card.hasBatteryInfo
                        spacing: Kirigami.Units.smallSpacing / 2
                        Kirigami.Icon {
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            source: card.batteryIface ? card.batteryIface.iconName : "battery-missing-symbolic"
                        }
                        PC3.Label {
                            text: card.batteryIface
                                ? ("Akku " + card.batteryIface.charge + " %" + (card.batteryIface.isCharging ? " (lädt)" : ""))
                                : ""
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                        }
                    }

                    RowLayout {
                        visible: card.hasConnectivityInfo
                        spacing: Kirigami.Units.smallSpacing / 2
                        Kirigami.Icon {
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            source: card.connectivityIface ? card.connectivityIface.iconName : "network-mobile-off"
                        }
                        PC3.Label {
                            text: card.cellularText
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // Quick actions row
                RowLayout {
                    Layout.fillWidth: true
                    visible: card.reachable
                    spacing: Kirigami.Units.smallSpacing

                    PC3.ToolButton {
                        visible: card.shareChecker.available
                        icon.name: "document-share"
                        text: "Datei senden"
                        Accessible.name: "Datei(en) an Gerät senden"
                        PC3.ToolTip.text: "Datei(en) auswählen oder per Drag & Drop hierher ziehen"
                        PC3.ToolTip.visible: hovered
                        PC3.ToolTip.delay: 500
                        onClicked: page.view.openShareFileDialog(card.deviceId, card.model.name || card.model.display || "")
                    }

                    Item { Layout.fillWidth: true }

                    RoundButton {
                        visible: card.sftpChecker.available
                        iconName: "folder-remote"
                        tooltip: "Dateien durchsuchen"
                        onClicked: {
                            KDEConnect.SftpDbusInterfaceFactory.create(card.deviceId).startBrowsing()
                            page.view.plasmoidItem.expanded = false
                        }
                    }
                    RoundButton {
                        visible: card.clipboardChecker.available
                        iconName: "edit-paste"
                        tooltip: "Zwischenablage senden"
                        onClicked: KDEConnect.ClipboardDbusInterfaceFactory.create(card.deviceId).sendClipboard()
                    }
                    RoundButton {
                        visible: card.smsChecker.available
                        iconName: "mail-message"
                        tooltip: "SMS öffnen"
                        onClicked: {
                            KDEConnect.SmsDbusInterfaceFactory.create(card.deviceId).launchApp()
                            page.view.plasmoidItem.expanded = false
                        }
                    }
                    RoundButton {
                        visible: card.findMyPhoneChecker.available
                        iconName: "preferences-desktop-notification-bell"
                        tooltip: "Gerät klingeln lassen"
                        onClicked: KDEConnect.FindMyPhoneDbusInterfaceFactory.create(card.deviceId).ring()
                    }
                }

                // Remote phone notifications
                KDEConnect.NotificationsModel {
                    id: notificationsModel
                    deviceId: card.reachable && card.notificationsChecker.available ? card.deviceId : ""
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: card.reachable && card.notificationsChecker.available && notificationsModel.count > 0
                    spacing: Kirigami.Units.smallSpacing / 2

                    RowLayout {
                        Layout.fillWidth: true
                        PC3.Label {
                            Layout.fillWidth: true
                            text: "Benachrichtigungen (" + notificationsModel.count + ")"
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                        }
                        PC3.ToolButton {
                            visible: notificationsModel.isAnyDismissable
                            text: "Alle verwerfen"
                            font: Kirigami.Theme.smallFont
                            onClicked: notificationsModel.dismissAll()
                        }
                    }

                    Repeater {
                        model: notificationsModel
                        delegate: Rectangle {
                            id: notifRow
                            required property var model
                            Layout.fillWidth: true
                            implicitHeight: notifInner.implicitHeight + Kirigami.Units.smallSpacing * 1.5
                            radius: Kirigami.Units.gridUnit / 3
                            color: Qt.alpha(Kirigami.Theme.textColor, 0.06)

                            RowLayout {
                                id: notifInner
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.smallSpacing * 0.75
                                spacing: Kirigami.Units.smallSpacing

                                Kirigami.Icon {
                                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                                    source: notifRow.model.appIcon || "notifications"
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    PC3.Label {
                                        Layout.fillWidth: true
                                        text: [notifRow.model.appName, notifRow.model.title].filter(s => s && s !== "").join(" · ")
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                        font.bold: true
                                    }
                                    PC3.Label {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: notifRow.model.notitext || ""
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font: Kirigami.Theme.smallFont
                                        opacity: 0.75
                                    }
                                }
                                RoundButton {
                                    visible: Boolean(notifRow.model.dismissable)
                                    iconName: "window-close"
                                    tooltip: "Verwerfen"
                                    onClicked: if (notifRow.model.dbusInterface) notifRow.model.dbusInterface.dismiss()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
