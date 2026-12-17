import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// Shared frame of the sub pages: back button, title, switch, content, settings link.
Item {
    id: page

    required property var backend
    required property var view
    property string title
    property string settingsModule
    property bool showSwitch: false
    property bool switchChecked: false
    readonly property real desiredHeight: Kirigami.Units.gridUnit * 32
    default property alias content: column.data

    signal switchToggled(bool checked)
    signal settingsRequested()

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            Layout.fillWidth: true
            RoundButton {
                iconName: "go-previous-symbolic"
                tooltip: "Zurück"
                onClicked: page.view.closePage()
            }
            Kirigami.Heading {
                Layout.fillWidth: true
                level: 3
                text: page.title
            }
            PC3.Switch {
                visible: page.showSwitch
                checked: page.switchChecked
                Accessible.name: page.title
                onToggled: page.switchToggled(checked)
            }
        }

        QQC2.ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            ColumnLayout {
                id: column
                width: scroll.availableWidth
                spacing: Kirigami.Units.smallSpacing
            }
        }

        PC3.Button {
            Layout.fillWidth: true
            icon.name: "configure"
            text: page.title + "-Einstellungen…"
            onClicked: page.settingsModule !== "" ? page.view.openSettings(page.settingsModule) : page.settingsRequested()
        }
    }
}
