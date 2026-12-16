import QtQuick
import org.kde.kcmutils as KCMUtils

QtObject {
    function open(module) {
        KCMUtils.KCMLauncher.openSystemSettings(module)
    }
}
