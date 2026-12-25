pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.networkmanagement as PlasmaNM

DetailPage {
    id: page

    title: "Netzwerk"
    settingsModule: "kcm_networkmanagement"

    // Object path of the network whose password field is open.
    property string passwordPath: ""
    property string errorText: ""

    Connections {
        target: page.backend.nmHandler
        function onConnectionActivationFailed(connectionPath, message) {
            page.errorText = "Verbindung fehlgeschlagen" + (message ? ": " + message : ".")
        }
    }

    // Keep the list fresh while the page is visible.
    Timer {
        interval: 15000
        repeat: true
        triggeredOnStart: true
        running: page.backend.wifiEnabled && page.view.plasmoidItem.expanded
        onTriggered: page.backend.nmHandler.requestScan()
    }

    component NetworkList: Repeater {
        id: list
        property bool wireless: true

        model: KItemModels.KSortFilterProxyModel {
            sourceModel: page.backend.networkModel
            filterRowCallback: (row, parent) => {
                const type = sourceModel.data(sourceModel.index(row, 0, parent), sourceModel.KItemModels.KRoleNames.role("Type"))
                return (type === PlasmaNM.Enums.Wireless) === list.wireless
            }
        }

        delegate: ColumnLayout {
            id: network

            required property var model
            readonly property bool connected: model.ConnectionState === PlasmaNM.Enums.Activated
            readonly property bool secured: list.wireless && model.SecurityType !== PlasmaNM.Enums.NoneSecurity
                && model.SecurityType !== -1
            readonly property bool needsPassword: list.wireless && !model.Uuid
                && (model.SecurityType === PlasmaNM.Enums.StaticWep || model.SecurityType === PlasmaNM.Enums.WpaPsk
                    || model.SecurityType === PlasmaNM.Enums.Wpa2Psk || model.SecurityType === PlasmaNM.Enums.SAE)
            readonly property bool needsEnterprise: list.wireless && !model.Uuid && secured && !needsPassword
            readonly property bool passwordOpen: page.passwordPath !== "" && page.passwordPath === model.SpecificPath
            // WEP keys may be shorter than the WPA minimum of eight characters.
            readonly property int minimumLength: model.SecurityType === PlasmaNM.Enums.StaticWep ? 5 : 8

            function activate() {
                page.errorText = ""
                if (connected || model.ConnectionState === PlasmaNM.Enums.Activating) {
                    page.backend.nmHandler.deactivateConnection(model.ConnectionPath, model.DevicePath)
                } else if (model.Uuid) {
                    page.backend.nmHandler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
                } else if (needsPassword) {
                    page.passwordPath = passwordOpen ? "" : model.SpecificPath
                } else if (needsEnterprise) {
                    page.view.openSettings("kcm_networkmanagement")
                } else {
                    page.backend.nmHandler.addAndActivateConnection(model.DevicePath, model.SpecificPath)
                }
            }

            function submitPassword() {
                if (password.text.length < minimumLength) return
                page.backend.nmHandler.addAndActivateConnection(model.DevicePath, model.SpecificPath, password.text)
                password.text = ""
                page.passwordPath = ""
            }

            Layout.fillWidth: true
            spacing: 0

            ListRow {
                iconName: network.model.ConnectionIcon
                title: network.model.ItemUniqueName
                subtitle: {
                    if (network.model.ConnectionState === PlasmaNM.Enums.Activating) return "Verbinde…"
                    const parts = []
                    if (network.connected) parts.push("Verbunden, klicken zum Trennen")
                    else if (network.model.Uuid) parts.push("Gespeichert")
                    if (list.wireless && network.model.Signal > 0) parts.push(network.model.Signal + " %")
                    if (network.secured) parts.push("gesichert")
                    return parts.join(" · ")
                }
                current: network.connected
                busy: network.model.ConnectionState === PlasmaNM.Enums.Activating
                onClicked: network.activate()

                PC3.ToolButton {
                    id: forgetBtn
                    visible: list.wireless && !!network.model.Uuid
                    icon.name: "edit-delete"
                    Accessible.name: "Netzwerk vergessen"
                    PC3.ToolTip.text: "Netzwerk vergessen"
                    PC3.ToolTip.visible: hovered
                    // First click arms the button, second click deletes.
                    property bool armed: false
                    text: armed ? "Vergessen?" : ""
                    display: armed ? PC3.ToolButton.TextBesideIcon : PC3.ToolButton.IconOnly
                    Timer {
                        id: disarmTimer
                        interval: 4000
                        onTriggered: forgetBtn.armed = false
                    }
                    onClicked: {
                        if (armed) {
                            disarmTimer.stop()
                            armed = false
                            page.backend.nmHandler.removeConnection(network.model.ConnectionPath)
                        } else {
                            armed = true
                            disarmTimer.restart()
                        }
                    }
                    onHoveredChanged: if (!hovered) {
                        disarmTimer.stop()
                        armed = false
                    }
                }
            }

            RowLayout {
                visible: network.passwordOpen
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.gridUnit * 2

                PlasmaExtras.PasswordField {
                    id: password
                    Layout.fillWidth: true
                    onVisibleChanged: if (visible) forceActiveFocus()
                    onAccepted: network.submitPassword()
                }
                PC3.Button {
                    text: "Verbinden"
                    enabled: password.text.length >= network.minimumLength
                    onClicked: network.submitPassword()
                }
            }
        }
    }

    PC3.Label {
        Layout.fillWidth: true
        visible: page.errorText !== ""
        text: page.errorText
        textFormat: Text.PlainText
        color: Kirigami.Theme.negativeTextColor
        wrapMode: Text.WordWrap
    }

    SectionLabel { text: "Kabel und VPN"; visible: wiredList.count > 0 }
    NetworkList { id: wiredList; wireless: false }

    RowLayout {
        Layout.fillWidth: true
        visible: page.backend.wifiAvailable
        SectionLabel {
            Layout.fillWidth: true
            text: page.backend.wifiEnabled ? "WLAN" : "WLAN ist ausgeschaltet"
        }
        PC3.Switch {
            checked: page.backend.wifiEnabled
            Accessible.name: "WLAN"
            onToggled: page.backend.nmHandler.enableWireless(checked)
        }
    }
    NetworkList { wireless: true }
}
