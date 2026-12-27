import QtQuick 2.6

QtObject {
    id: cfg

    readonly property string modVersion: "1.0"
    readonly property string dataDir: "/fs/images/fmods_mods_data/syncdrivelog"
    readonly property string ipcDir: "/fs/tmpfs/syncdrivelog"

    readonly property string langsDir: "file://" + dataDir + "/langs"
    readonly property string docsDir: "file://" + dataDir + "/docs"

    readonly property string cmdUrl: "file://" + ipcDir + "/cmd.txt"
    readonly property string statusUrl: "file://" + ipcDir + "/status.json"
    readonly property string settingsUrl: "file://" + ipcDir + "/settings.json"
    readonly property string fuelUrl: "file://" + ipcDir + "/fuel.json"
    readonly property string tripsUrl: "file://" + ipcDir + "/trips.json"
    readonly property string maintenanceUrl: "file://" + ipcDir + "/maintenance.json"
    readonly property string dashboardUrl: "file://" + ipcDir + "/dashboard.json"
    readonly property string usbUrl: "file://" + ipcDir + "/usb_status.json"

    readonly property string customBgDir: "/fs/images/custom_background"
    readonly property string syncMoodDir: "/fs/images/fmods_mods_data/syncmood"
}
