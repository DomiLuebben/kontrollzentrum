pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.private.mpris as Mpris

QQC2.ScrollView {
    id: overview

    required property var backend
    required property var view
    readonly property real desiredHeight: mainColumn.implicitHeight + topPadding + bottomPadding

    contentWidth: availableWidth
    QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

    ColumnLayout {
        id: mainColumn
        width: overview.availableWidth
        spacing: Kirigami.Units.largeSpacing

        // Session row
        RowLayout {
            Layout.fillWidth: true
            RoundButton {
                iconName: "configure"
                tooltip: "Systemeinstellungen"
                onClicked: overview.view.openSettings("kcm_landingpage")
            }
            PC3.ToolButton {
                visible: overview.backend.hasBattery
                icon.name: overview.backend.batteryIcon
                text: overview.backend.batteryPercent + " %"
                Accessible.name: overview.backend.batteryTooltip
                PC3.ToolTip.text: overview.backend.batteryTooltip
                PC3.ToolTip.visible: hovered
                PC3.ToolTip.delay: 500
                onClicked: overview.view.openSettings("kcm_powerdevilprofilesconfig")
            }
            Item { Layout.fillWidth: true }
            RoundButton {
                iconName: "system-lock-screen"
                tooltip: "Bildschirm sperren"
                visible: overview.backend.session.canLock
                onClicked: {
                    overview.view.close()
                    overview.backend.session.lock()
                }
            }
            RoundButton {
                iconName: "system-suspend"
                tooltip: "Bereitschaft"
                visible: overview.backend.session.canSuspend
                onClicked: {
                    overview.view.close()
                    overview.backend.session.suspend()
                }
            }
            RoundButton {
                iconName: "system-log-out"
                tooltip: "Abmelden"
                visible: overview.backend.session.canLogout
                onClicked: {
                    overview.view.close()
                    overview.backend.session.requestLogout()
                }
            }
            RoundButton {
                iconName: "system-reboot"
                tooltip: "Neu starten"
                visible: overview.backend.session.canReboot
                onClicked: {
                    overview.view.close()
                    overview.backend.session.requestReboot()
                }
            }
            RoundButton {
                iconName: "system-shutdown"
                tooltip: "Herunterfahren"
                visible: overview.backend.session.canShutdown
                onClicked: {
                    overview.view.close()
                    overview.backend.session.requestShutdown()
                }
            }
        }

        // Top block like macOS: connections on the left, quick switches on the right.
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing * 2

            Card {
                Layout.preferredWidth: Math.round(mainColumn.width * 0.52)
                Layout.fillWidth: false
                Layout.fillHeight: true
                implicitHeight: connections.implicitHeight + Kirigami.Units.smallSpacing * 2

                ColumnLayout {
                    id: connections
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing
                    spacing: 0

                    // One network tile: it shows the cable when that is what carries the connection.
                    Tile {
                        readonly property var wired: overview.backend.wired
                        readonly property bool cable: !!wired && (wired.connected || overview.backend.wifiSsid === "")
                        title: cable ? "LAN" : overview.backend.wifiAvailable ? "WLAN" : "Netzwerk"
                        subtitle: (cable ? (wired.connected ? "Verbunden" : "Nicht verbunden")
                            : !overview.backend.wifiAvailable ? "Nicht verbunden"
                            : !overview.backend.wifiEnabled ? "Aus"
                            : overview.backend.wifiSsid || "Nicht verbunden")
                            + (overview.backend.vpnActive ? " · VPN" : "")
                        iconName: cable ? "network-wired-activated"
                            : overview.backend.wifiAvailable && overview.backend.wifiEnabled ? "network-wireless" : "network-wireless-disconnected"
                        badgeName: overview.backend.vpnActive ? "object-locked" : ""
                        // NetworkManager reports Wi-Fi as enabled even without any Wi-Fi hardware.
                        active: cable ? wired.connected : overview.backend.wifiAvailable && overview.backend.wifiEnabled
                        hasPage: true
                        onToggled: cable ? overview.backend.toggleWired()
                            : overview.backend.wifiAvailable
                                ? overview.backend.nmHandler.enableWireless(!overview.backend.wifiEnabled)
                                : overview.view.openPage("Wifi")
                        onOpened: overview.view.openPage("Wifi")
                    }
                    Tile {
                        readonly property var devices: overview.backend.connectedBluetoothDevices
                        title: "Bluetooth"
                        subtitle: !overview.backend.bluetoothAvailable ? "Kein Adapter"
                            : !overview.backend.bluetoothEnabled ? "Aus"
                            : devices.length === 0 ? "An"
                            : devices.length === 1 ? devices[0].name
                            : devices.length + " Geräte"
                        iconName: "network-bluetooth"
                        active: overview.backend.bluetoothEnabled
                        hasPage: true
                        onToggled: overview.backend.setBluetoothEnabled(!overview.backend.bluetoothEnabled)
                        onOpened: overview.view.openPage("Bluetooth")
                    }
                    Tile {
                        title: "KDE Connect"
                        subtitle: overview.backend.kdeConnectPairedCount === 0 ? "Keine Geräte"
                            : overview.backend.kdeConnectReachableCount === 0 ? "Nicht erreichbar"
                            : overview.backend.kdeConnectReachableCount === 1 ? overview.backend.kdeConnectFirstDeviceName
                            : overview.backend.kdeConnectReachableCount + " Geräte"
                        iconName: "smartphone-symbolic"
                        active: overview.backend.kdeConnectReachableCount > 0
                        hasPage: true
                        onToggled: overview.view.openPage("KdeConnect")
                        onOpened: overview.view.openPage("KdeConnect")
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Kirigami.Units.smallSpacing * 2

                SquareTile {
                    wide: true
                    title: "Nicht stören"
                    subtitle: active ? "An" : "Aus"
                    iconName: active ? "notifications-disabled-symbolic" : "notifications-symbolic"
                    active: overview.backend.doNotDisturb
                    onToggled: overview.backend.setDoNotDisturb(!active)
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing * 2

                    SquareTile {
                        title: "Nachtlicht"
                        iconName: "redshift-status-on"
                        active: overview.backend.nightLightEnabled && overview.backend.nightLightConstant
                        onToggled: overview.backend.setNightLight(!active)
                    }
                    SquareTile {
                        title: "Wach"
                        iconName: "view-visible-symbolic"
                        active: overview.backend.inhibition.isManuallyInhibited
                        onToggled: active ? overview.backend.inhibition.uninhibit()
                            : overview.backend.inhibition.inhibit("Im Kontrollzentrum aktiviert")
                    }
                }
            }
        }

        // One brightness card per controllable screen
        Repeater {
            id: displays
            model: overview.backend.brightness.displays
            delegate: Card {
                id: bcard
                required property string displayName
                required property string label
                required property int brightness
                required property int maxBrightness
                Layout.fillWidth: true
                implicitHeight: bright.implicitHeight + Kirigami.Units.largeSpacing * 1.6

                SliderRow {
                    id: bright
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing * 0.8
                    title: "Anzeige" + (displays.count > 1 ? " · " + bcard.label : "")
                    iconName: "brightness-high-symbolic"
                    iconToggles: false
                    value: bcard.maxBrightness > 0 ? bcard.brightness / bcard.maxBrightness : 0
                    // Never go fully black on screens without a backlight floor.
                    onMoved: ratio => overview.backend.brightness.setBrightness(bcard.displayName,
                        Math.round(Math.max(0.05, ratio) * bcard.maxBrightness))
                }
            }
        }

        Card {
            Layout.fillWidth: true
            implicitHeight: sound.implicitHeight + Kirigami.Units.largeSpacing * 1.6

            SliderRow {
                id: sound
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing * 0.8
                title: "Ton"
                iconName: overview.backend.volumeIcon + "-symbolic"
                enabled: !!overview.backend.sink
                value: overview.backend.sink ? overview.backend.sink.volume / overview.backend.normalVolume : 0
                showArrow: true
                onIconClicked: overview.backend.sink.muted = !overview.backend.sink.muted
                onMoved: ratio => overview.backend.setVolume(overview.backend.sink, ratio)
                onArrowClicked: overview.view.openPage("Audio")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing * 2

            SquareTile {
                wide: true
                title: "Mikrofon"
                subtitle: !overview.backend.source ? "Kein Gerät" : overview.backend.source.muted ? "Stumm" : "An"
                iconName: active ? "audio-input-microphone-symbolic" : "microphone-sensitivity-muted-symbolic"
                active: !!overview.backend.source && !overview.backend.source.muted
                onToggled: if (overview.backend.source) overview.backend.source.muted = !overview.backend.source.muted
            }
            SquareTile {
                readonly property var labels: ({ "power-saver": "Energiesparen", "balanced": "Ausgewogen", "performance": "Leistung" })
                readonly property var profiles: overview.backend.power.profiles
                function next() {
                    const i = profiles.indexOf(overview.backend.power.activeProfile)
                    overview.backend.power.setProfile(profiles[(i + 1) % profiles.length])
                }
                wide: true
                visible: profiles.length > 1
                title: "Energie"
                subtitle: labels[overview.backend.power.activeProfile] || overview.backend.power.activeProfile
                iconName: "speedometer-symbolic"
                active: overview.backend.power.activeProfile !== "balanced"
                onToggled: next()
            }
        }

        // Media controls, only while a player exists
        Rectangle {
            id: media
            readonly property var player: overview.backend.player
            Layout.fillWidth: true
            implicitHeight: mediaRow.implicitHeight + Kirigami.Units.largeSpacing * 2
            visible: !!player
            radius: Kirigami.Units.gridUnit * 0.9
            color: Qt.alpha(Kirigami.Theme.textColor, 0.07)
            border.width: 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.06)

            RowLayout {
                id: mediaRow
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.large
                    Layout.preferredHeight: Kirigami.Units.iconSizes.large
                    source: media.player ? (media.player.artUrl || media.player.iconName) : ""
                    fallback: "media-album-cover"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PC3.Label {
                        Layout.fillWidth: true
                        text: media.player ? (media.player.track || media.player.identity) : ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.bold: true
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        text: media.player ? media.player.artist : ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        opacity: 0.7
                    }
                }
                PC3.ToolButton {
                    icon.name: "media-skip-backward"
                    Accessible.name: "Vorheriger Titel"
                    enabled: !!media.player && media.player.canGoPrevious
                    onClicked: media.player.Previous()
                }
                PC3.ToolButton {
                    icon.name: media.player && media.player.playbackStatus === Mpris.PlaybackStatus.Playing
                        ? "media-playback-pause" : "media-playback-start"
                    Accessible.name: "Wiedergabe oder Pause"
                    enabled: !!media.player && media.player.canControl
                    onClicked: media.player.PlayPause()
                }
                PC3.ToolButton {
                    icon.name: "media-skip-forward"
                    Accessible.name: "Nächster Titel"
                    enabled: !!media.player && media.player.canGoNext
                    onClicked: media.player.Next()
                }
            }
        }

        NotificationList {
            Layout.fillWidth: true
            backend: overview.backend
            view: overview.view
        }
    }
}
