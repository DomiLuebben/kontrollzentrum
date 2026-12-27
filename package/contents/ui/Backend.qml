import QtQuick
import org.kde.bluezqt as BluezQt
import org.kde.kdeconnect as KDEConnect
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.private.volume
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.sessions
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.plasma5support as P5Support
import org.kde.kitemmodels as KItemModels

// Single place that talks to the system. All views bind to this item.
Item {
    id: backend

    // ---- Network ----
    // Writable so tests can swap in a recorder for calls that must not run for real.
    property var nmHandler: handlerImpl
    readonly property alias networkModel: appletProxyModel
    readonly property bool wifiAvailable: availableDevices.wirelessDeviceAvailable
    readonly property bool wifiEnabled: enabledConnections.wirelessEnabled && enabledConnections.wirelessHwEnabled
    readonly property string wifiSsid: wirelessStatus.wifiSSID
    readonly property string networkIcon: connectionIcon.connectionIcon
    readonly property string networkSummary: networkStatus.activeConnections

    PlasmaNM.Handler { id: handlerImpl }
    PlasmaNM.AvailableDevices { id: availableDevices }
    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.WirelessStatus { id: wirelessStatus }
    PlasmaNM.NetworkStatus { id: networkStatus }
    PlasmaNM.ConnectionIcon { id: connectionIcon; connectivity: networkStatus.connectivity }
    PlasmaNM.NetworkModel { id: connectionModel }
    PlasmaNM.AppletProxyModel { id: appletProxyModel; sourceModel: connectionModel }

    // Cable connections. The applet model only lists those that can be used right now.
    readonly property var wired: {
        for (let i = 0; i < wiredEntries.count; ++i) {
            const entry = wiredEntries.objectAt(i)
            if (entry && entry.connected) return entry
        }
        return wiredEntries.count > 0 ? wiredEntries.objectAt(0) : null
    }

    function toggleWired() {
        if (!wired) return
        const data = wired.model
        if (wired.connected) {
            nmHandler.deactivateConnection(data.ConnectionPath, data.DevicePath)
        } else {
            nmHandler.activateConnection(data.ConnectionPath, data.DevicePath, data.SpecificPath)
        }
    }

    Instantiator {
        id: wiredEntries
        model: KItemModels.KSortFilterProxyModel {
            sourceModel: appletProxyModel
            filterRowCallback: (row, parent) => sourceModel.data(sourceModel.index(row, 0, parent),
                sourceModel.KItemModels.KRoleNames.role("Type")) === PlasmaNM.Enums.Wired
        }
        delegate: QtObject {
            required property var model
            readonly property string name: model.ItemUniqueName
            readonly property bool connected: model.ConnectionState === PlasmaNM.Enums.Activated
        }
    }

    // VPN and WireGuard tunnels, including ones another program brought up (NordVPN and the like).
    // The icon Plasma itself would show is asked as well.
    readonly property string vpnName: {
        for (let i = 0; i < vpnEntries.count; ++i) {
            const entry = vpnEntries.objectAt(i)
            if (entry && entry.connected) return entry.name
        }
        return ""
    }
    // NetworkManager's number for WireGuard (NordLynx too); the QML enum has no name for it.
    readonly property int wireGuardType: 19
    readonly property bool vpnActive: vpnName !== "" || networkIcon.indexOf("-locked") !== -1

    Instantiator {
        id: vpnEntries
        model: KItemModels.KSortFilterProxyModel {
            sourceModel: appletProxyModel
            filterRowCallback: (row, parent) => {
                const type = sourceModel.data(sourceModel.index(row, 0, parent),
                    sourceModel.KItemModels.KRoleNames.role("Type"))
                return type === PlasmaNM.Enums.Vpn || type === backend.wireGuardType
            }
        }
        delegate: QtObject {
            required property var model
            readonly property string name: model.ItemUniqueName
            readonly property bool connected: model.ConnectionState === PlasmaNM.Enums.Activated
        }
    }

    // ---- Bluetooth ----
    readonly property var bluetooth: BluezQt.Manager
    readonly property bool bluetoothAvailable: BluezQt.Manager.adapters.length > 0
    readonly property bool bluetoothEnabled: BluezQt.Manager.bluetoothOperational
    readonly property var bluetoothAdapter: BluezQt.Manager.usableAdapter
        || (BluezQt.Manager.adapters.length > 0 ? BluezQt.Manager.adapters[0] : null)
    readonly property var connectedBluetoothDevices: BluezQt.Manager.devices.filter(d => d.connected)
    readonly property int bluetoothConnectedCount: connectedBluetoothDevices.length

    function setBluetoothEnabled(enable) {
        BluezQt.Manager.bluetoothBlocked = !enable
        for (const adapter of BluezQt.Manager.adapters) {
            adapter.powered = enable
        }
    }

    // ---- Audio ----
    readonly property var sink: PreferredDevice.sink
    readonly property var source: PreferredDevice.source
    readonly property int normalVolume: PulseAudio.NormalVolume
    readonly property string volumeIcon: {
        if (!sink || sink.muted || sink.volume <= 0) return "audio-volume-muted"
        const ratio = sink.volume / normalVolume
        return ratio < 0.34 ? "audio-volume-low" : ratio < 0.67 ? "audio-volume-medium" : "audio-volume-high"
    }

    function setVolume(device, ratio) {
        if (!device) return
        // Another mixer may have amplified the device; stepping must not cut that to 100 %.
        const ceiling = Math.max(1, device.volume / normalVolume)
        device.volume = Math.round(Math.max(0, Math.min(ceiling, ratio)) * normalVolume)
        device.muted = false
    }

    function stepVolume(steps) {
        if (!sink) return
        const current = sink.volume / normalVolume
        // Never amplify beyond 100 % from here.
        if (steps > 0 && current >= 1) return
        const next = current + steps * 0.05
        setVolume(sink, steps > 0 ? Math.min(1, next) : next)
    }

    // ---- Brightness, night light, power, battery ----
    readonly property alias brightness: screenBrightness
    readonly property alias power: powerProfiles
    readonly property alias inhibition: inhibitionControl

    ScreenBrightnessControl { id: screenBrightness; isSilent: false }
    PowerProfilesControl { id: powerProfiles }
    InhibitionControl { id: inhibitionControl }

    P5Support.DataSource {
        id: pmSource
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }

    readonly property bool hasBattery: Boolean(pmSource.data["Battery"]?.["Has Cumulative"])
    readonly property int batteryPercent: Math.round(pmSource.data["Battery"]?.["Percent"] ?? 0)
    readonly property string batteryState: pmSource.data["Battery"]?.["State"] ?? ""
    readonly property bool batteryPluggedIn: Boolean(pmSource.data["AC Adapter"]?.["Plugged in"])
    // Plugged in is not enough: with a charge limit the state is "NoCharge".
    readonly property bool batteryCharging: batteryState === "Charging"
    readonly property int batteryRemainingMsec: pmSource.data["Battery"]?.["Smoothed Remaining msec"]
        ?? pmSource.data["Battery"]?.["Remaining msec"] ?? 0
    readonly property string batteryIcon: {
        const suffix = batteryCharging ? "-charging" : ""
        if (batteryPercent >= 90) return "battery-full" + suffix
        if (batteryPercent >= 50) return "battery-good" + suffix
        if (batteryPercent >= 20) return "battery-low" + suffix
        if (batteryPercent >= 5) return "battery-caution" + suffix
        return batteryCharging ? "battery-caution-charging" : "battery-empty"
    }
    readonly property string batteryTooltip: {
        let status = batteryState === "FullyCharged" ? "Vollständig geladen"
            : batteryCharging ? "Wird geladen"
            : batteryState === "Discharging" ? "Entlädt"
            : batteryPluggedIn ? "Netzbetrieb" : ""
        if (batteryRemainingMsec > 0 && (batteryState === "Discharging" || batteryCharging)) {
            const totalMin = Math.round(batteryRemainingMsec / 60000)
            const h = Math.floor(totalMin / 60)
            const m = totalMin % 60
            const timeStr = h > 0 ? (h + " Std. " + m + " Min.") : (m + " Min.")
            status += (status !== "" ? " · " : "") + "Verbleibend: " + timeStr
        }
        return "Akku: " + batteryPercent + " %" + (status !== "" ? " · " + status : "")
            + "\nKlicken für Energieeinstellungen"
    }

    property bool nightLightEnabled: false
    // False while the night light only follows the day and night schedule.
    property bool nightLightConstant: false

    readonly property string nightKey: "--file kwinrc --group NightColor --key "

    // KWin's schedule mode does nothing during the day, so switching on here means "warm now".
    // The mode the user had before is kept and put back when switching off.
    function setNightLight(enable) {
        nightLightEnabled = enable
        nightLightConstant = enable
        shell.run(nightLightCommand(enable))
        refreshNightLight()
    }

    function nightLightCommand(enable) {
        const read = "kreadconfig6 " + nightKey
        const write = "kwriteconfig6 " + nightKey
        return enable
            ? "m=$(" + read + "Mode); a=$(" + read + "Active); "
                + "if [ \"$m\" != Constant ] || [ \"$a\" != true ]; then "
                + write + "ModeBeforeControlCenter \"${m:-DarkLight}\"; "
                + write + "ActiveBeforeControlCenter \"${a:-false}\"; fi; "
                + write + "Mode --notify Constant; " + write + "Active --type bool --notify true"
            : "p=$(" + read + "ModeBeforeControlCenter); a=$(" + read + "ActiveBeforeControlCenter); "
                + "if [ -n \"$p\" ]; then "
                + write + "Mode --notify \"$p\"; "
                + write + "Active --type bool --notify \"${a:-false}\"; "
                + write + "ModeBeforeControlCenter --delete; "
                + write + "ActiveBeforeControlCenter --delete; "
                + "else " + write + "Active --type bool --notify false; fi"
    }

    function refreshNightLight() {
        shell.run("kreadconfig6 " + nightKey + "Active; kreadconfig6 " + nightKey + "Mode")
    }

    // Runs fixed commands only; no user input ever reaches this.
    // One at a time: switching on and off quickly must not let two scripts overlap.
    P5Support.DataSource {
        id: shell
        property var queue: []
        property bool running: false
        engine: "executable"
        onNewData: (command, data) => {
            // A pending command will change the state again, so this answer is already outdated.
            if (command.startsWith("kreadconfig6") && queue.length === 0) {
                const [active, mode] = data.stdout.split("\n")
                backend.nightLightEnabled = active === "true"
                backend.nightLightConstant = mode === "Constant"
            }
            disconnectSource(command)
            running = false
            Qt.callLater(next)
        }
        function run(command) {
            queue.push(command)
            next()
        }
        function next() {
            if (running || queue.length === 0) return
            running = true
            connectSource(queue.shift())
        }
    }

    // ---- Do not disturb ----
    property date now: new Date()
    readonly property bool doNotDisturb: {
        const until = notificationSettings.notificationsInhibitedUntil
        return until !== undefined && !isNaN(until.getTime()) && until > now
    }

    // Pick up a change made elsewhere, such as in the system tray.
    function refreshDoNotDisturb() {
        notificationSettings.load()
        now = new Date()
    }

    function setDoNotDisturb(enable) {
        now = new Date()
        if (enable) {
            const until = new Date()
            until.setFullYear(until.getFullYear() + 1)
            notificationSettings.notificationsInhibitedUntil = until
        } else {
            notificationSettings.notificationsInhibitedUntil = undefined
            notificationSettings.revokeApplicationInhibitions()
        }
        notificationSettings.save()
    }

    NotificationManager.Settings { id: notificationSettings }

    // ---- Notification history ----
    // The same store the system tray applet shows; popups stay with that applet.
    readonly property alias notifications: history
    readonly property int unreadCount: history.unreadNotificationsCount

    function markNotificationsRead() {
        history.lastRead = undefined
    }

    function closeAllNotifications() {
        for (let row = history.count - 1; row >= 0; --row) {
            history.close(history.index(row, 0))
        }
    }

    NotificationManager.Notifications {
        id: history
        showExpired: true
        showDismissed: true
        showJobs: false
        sortMode: NotificationManager.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        groupMode: NotificationManager.Notifications.GroupDisabled
        blacklistedDesktopEntries: notificationSettings.historyBlacklistedApplications
        blacklistedNotifyRcNames: notificationSettings.historyBlacklistedServices
    }

    // ---- KDE Connect ----
    readonly property alias kdeConnectPairedModel: kdeConnectPaired
    readonly property alias kdeConnectReachableModel: kdeConnectReachable
    readonly property int kdeConnectPairedCount: kdeConnectPaired.count
    readonly property int kdeConnectReachableCount: kdeConnectReachable.count
    readonly property string kdeConnectFirstDeviceName: kdeConnectReachableEntries.count > 0
        ? (kdeConnectReachableEntries.objectAt(0)?.summary ?? "") : ""

    KDEConnect.DevicesModel {
        id: kdeConnectPaired
        displayFilter: KDEConnect.DevicesModel.Paired
    }

    KDEConnect.DevicesModel {
        id: kdeConnectReachable
        displayFilter: KDEConnect.DevicesModel.Paired | KDEConnect.DevicesModel.Reachable
    }

    Instantiator {
        id: kdeConnectReachableEntries
        model: kdeConnectReachable
        delegate: QtObject {
            id: kcEntry
            required property var model
            readonly property string deviceId: model.deviceId
            readonly property string name: model.name || model.display || ""
            readonly property KDEConnect.DeviceDbusInterface device: KDEConnect.DeviceDbusInterfaceFactory.create(deviceId)
            readonly property KDEConnect.PluginChecker batteryChecker: KDEConnect.PluginChecker {
                pluginName: "battery"
                device: kcEntry.device
            }
            readonly property KDEConnect.BatteryDbusInterface batteryIface: batteryChecker.available
                ? KDEConnect.DeviceBatteryDbusInterfaceFactory.create(kcEntry.deviceId) : null
            readonly property KDEConnect.PluginChecker connectivityChecker: KDEConnect.PluginChecker {
                pluginName: "connectivity_report"
                device: kcEntry.device
            }
            readonly property KDEConnect.ConnectivityReportDbusInterface connectivityIface: connectivityChecker.available
                ? KDEConnect.DeviceConnectivityReportDbusInterfaceFactory.create(kcEntry.deviceId) : null
            readonly property string summary: {
                let text = name
                if (batteryIface && batteryIface.charge >= 0) {
                    text += " · " + batteryIface.charge + " %"
                }
                if (connectivityIface && connectivityIface.cellularNetworkType !== "") {
                    text += " · " + connectivityIface.cellularNetworkType
                }
                return text
            }
        }
    }

    // ---- Media and session ----
    readonly property var player: mprisModel.currentPlayer
    property var session: sessionManagement

    Mpris.Mpris2Model { id: mprisModel }
    SessionManagement { id: sessionManagement }

    // Without a starting point the model never counts anything as unread.
    Component.onCompleted: {
        refreshNightLight()
        markNotificationsRead()
    }
}
