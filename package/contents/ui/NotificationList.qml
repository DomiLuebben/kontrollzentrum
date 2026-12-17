import QtQuick
import QtQuick.Layouts
import org.kde.kdeconnect as KDEConnect
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.notificationmanager as NotificationManager

ColumnLayout {
    id: list

    required property var backend
    required property var view

    spacing: Kirigami.Units.smallSpacing

    Repeater {
        model: list.backend.kdeConnectReachableModel
        delegate: ColumnLayout {
            id: phoneSection

            required property var model
            readonly property string deviceId: model.deviceId
            readonly property string deviceName: model.name || model.display || "Handy"
            readonly property KDEConnect.DeviceDbusInterface device: KDEConnect.DeviceDbusInterfaceFactory.create(deviceId)
            readonly property KDEConnect.PluginChecker smsChecker: KDEConnect.PluginChecker {
                pluginName: "sms"
                device: phoneSection.device
            }

            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            visible: phoneNotifications.count > 0 || smsChecker.available

            KDEConnect.NotificationsModel {
                id: phoneNotifications
                deviceId: phoneSection.deviceId
            }

            RowLayout {
                Layout.fillWidth: true
                SectionLabel {
                    Layout.fillWidth: true
                    text: phoneSection.deviceName
                }
                PC3.ToolButton {
                    visible: phoneSection.smsChecker.available
                    icon.name: "mail-message"
                    text: "SMS"
                    onClicked: {
                        KDEConnect.SmsDbusInterfaceFactory.create(phoneSection.deviceId).launchApp()
                        list.view.plasmoidItem.expanded = false
                    }
                }
            }

            PC3.Label {
                Layout.fillWidth: true
                visible: phoneNotifications.count === 0
                text: "Keine Handy-Benachrichtigungen"
                textFormat: Text.PlainText
                font: Kirigami.Theme.smallFont
                opacity: 0.6
            }

            Repeater {
                model: phoneNotifications
                delegate: Rectangle {
                    id: phoneEntry

                    required property var model
                    property bool replying: false

                    Layout.fillWidth: true
                    implicitHeight: phoneContent.implicitHeight + Kirigami.Units.largeSpacing * 2
                    radius: Kirigami.Units.gridUnit
                    color: Qt.alpha(Kirigami.Theme.textColor, phoneArea.containsMouse ? 0.14 : 0.08)

                    MouseArea {
                        id: phoneArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    ColumnLayout {
                        id: phoneContent
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing
                        spacing: Kirigami.Units.smallSpacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.largeSpacing

                            Kirigami.Icon {
                                Layout.alignment: Qt.AlignTop
                                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                source: phoneEntry.model.appIcon || "kdeconnect"
                                fallback: "kdeconnect"
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                PC3.Label {
                                    Layout.fillWidth: true
                                    text: phoneEntry.model.appName || phoneSection.deviceName
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                    opacity: 0.7
                                }
                                PC3.Label {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: phoneEntry.model.title || ""
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.bold: true
                                }
                                PC3.Label {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: phoneEntry.model.notitext || ""
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                            }
                            PC3.ToolButton {
                                Layout.alignment: Qt.AlignTop
                                visible: Boolean(phoneEntry.model.repliable)
                                icon.name: "mail-reply-sender"
                                Accessible.name: "Antworten"
                                PC3.ToolTip.text: "Antworten"
                                PC3.ToolTip.visible: hovered
                                PC3.ToolTip.delay: 500
                                onClicked: {
                                    phoneEntry.replying = !phoneEntry.replying
                                    if (phoneEntry.replying) replyField.forceActiveFocus()
                                }
                            }
                            PC3.ToolButton {
                                Layout.alignment: Qt.AlignTop
                                visible: Boolean(phoneEntry.model.dismissable)
                                icon.name: "window-close-symbolic"
                                Accessible.name: "Benachrichtigung schließen"
                                onClicked: phoneEntry.model.dbusInterface.dismiss()
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: phoneEntry.replying
                            spacing: Kirigami.Units.smallSpacing

                            PC3.TextField {
                                id: replyField
                                Layout.fillWidth: true
                                placeholderText: "Antwort senden…"
                                onAccepted: sendReplyBtn.clicked()
                            }
                            PC3.ToolButton {
                                id: sendReplyBtn
                                icon.name: "document-send"
                                enabled: replyField.text.trim() !== ""
                                Accessible.name: "Senden"
                                onClicked: {
                                    phoneEntry.model.dbusInterface.sendReply(replyField.text)
                                    replyField.text = ""
                                    phoneEntry.replying = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        SectionLabel {
            Layout.fillWidth: true
            text: entries.count > 0 ? "Benachrichtigungen" : "Keine Benachrichtigungen"
        }
        PC3.ToolButton {
            visible: entries.count > 0
            icon.name: "edit-clear-history"
            text: "Alle löschen"
            onClicked: list.backend.closeAllNotifications()
        }
    }

    Repeater {
        id: entries
        model: list.backend.notifications

        delegate: Rectangle {
            id: entry

            required property int index
            required property var model

            Layout.fillWidth: true
            implicitHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 2
            radius: Kirigami.Units.gridUnit
            color: Qt.alpha(Kirigami.Theme.textColor, area.containsMouse ? 0.14 : 0.08)

            // A click opens the sending application, if it offers that.
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if (!entry.model.hasDefaultAction) return
                    const notifications = list.backend.notifications
                    list.view.plasmoidItem.expanded = false
                    notifications.invokeDefaultAction(notifications.index(entry.index, 0),
                        NotificationManager.Notifications.Close)
                }
            }

            RowLayout {
                id: content
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    source: entry.model.image || entry.model.iconName || entry.model.applicationIconName
                    fallback: "notifications"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PC3.Label {
                        Layout.fillWidth: true
                        text: [entry.model.applicationName,
                            Qt.formatDateTime(entry.model.updated || entry.model.created,
                                isToday(entry.model.updated || entry.model.created) ? "hh:mm" : "dd.MM. hh:mm")]
                            .filter(Boolean).join(" · ")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7

                        function isToday(date) {
                            return !!date && date.toDateString() === new Date().toDateString()
                        }
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        text: entry.model.summary || ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.bold: true
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        // The notification library has already reduced the body to harmless markup.
                        text: entry.model.body || ""
                        textFormat: Text.StyledText
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }
                PC3.ToolButton {
                    Layout.alignment: Qt.AlignTop
                    icon.name: "window-close-symbolic"
                    Accessible.name: "Benachrichtigung schließen"
                    onClicked: {
                        const notifications = list.backend.notifications
                        notifications.close(notifications.index(entry.index, 0))
                    }
                }
            }
        }
    }
}
