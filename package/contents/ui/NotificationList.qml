import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.notificationmanager as NotificationManager

ColumnLayout {
    id: list

    required property var backend
    required property var view

    spacing: Kirigami.Units.smallSpacing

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
