import QtQuick 2.6
import "components"

Item {
    id: root
    anchors.fill: parent
    width: 800
    height: 415

    property string modVersion: "1.0"
    property int currentTab: 0
    property bool quickAddFuelRequested: false
    property bool quickAddTripRequested: false
    property bool quickAddMaintRequested: false

    SyncDriveLogConfig { id: cfg }
    SyncDriveLogTheme  { id: theme }
    SyncDriveLogI18n   { id: i18n; langsDir: cfg.langsDir }
    SyncDriveLogBridge { id: bridge }
    SyncDriveLogData   { id: dataMgr; cfg: cfg }

    Component.onCompleted: {
        i18n.systemLocale = bridge.systemLocale;
        i18n.reload();
        dataMgr.initialLoad();
        if (bridge.vin !== "") {
            dataMgr.sendCommand("SET_VIN_IF_EMPTY", [bridge.vin]);
        }
        if (bridge.gpsUtcDate !== "" && bridge.gpsUtcDate.indexOf("20") === 0) {
            dataMgr.sendCommand("SET_CLOCK", [bridge.gpsUtcDate]);
        }
    }

    Connections {
        target: dataMgr
        onDataUpdated: {
            theme.applyFromSettings(dataMgr.settingsData);
            var selLang = dataMgr.settingsData.language || "auto";
            if (i18n.selectedLang !== selLang) {
                i18n.selectedLang = selLang;
                i18n.reload();
            }
        }
    }

    // 1. Arriere-plan adaptatif (transparent SYNC / degrade theme / image USB)
    Rectangle {
        anchors.fill: parent
        visible: theme.bgMode !== "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: theme.bgGradTop }
            GradientStop { position: 1.0; color: theme.bgGradBot }
        }
    }

    Image {
        anchors.fill: parent
        visible: theme.bgMode === "custom_usb" && theme.bgCustomPath !== ""
        source: theme.bgCustomPath
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    // 2. Layout principal : Barre verticale gauche + Zone contenu droite
    Row {
        anchors.fill: parent
        spacing: 0

        // Barre verticale gauche (~130 px)
        Rectangle {
            id: sidebar
            width: 130
            height: parent.height
            color: theme.sidebarColor

            Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: theme.borderColor
            }

            Column {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 5

                Repeater {
                    model: [
                        { idx: 0, key: "nav_board", fallback: "Bord",       icon: "assets/nav_board.png" },
                        { idx: 1, key: "nav_fuel",  fallback: "Carburant",  icon: "assets/nav_fuel.png"  },
                        { idx: 2, key: "nav_trips", fallback: "Trajets",    icon: "assets/nav_trips.png" },
                        { idx: 3, key: "nav_maint", fallback: "Entretiens", icon: "assets/nav_maint.png" },
                        { idx: 4, key: "nav_stats", fallback: "Stats",      icon: "assets/nav_stats.png" },
                        { idx: 5, key: "nav_tools", fallback: "Outils",     icon: "assets/nav_tools.png" }
                    ]
                    delegate: Rectangle {
                        width: sidebar.width - 12
                        height: Math.floor((sidebar.height - 12 - 25) / 6)
                        radius: 10
                        color: root.currentTab === modelData.idx
                               ? theme.hexToRgba(theme.accentHex, 0.28)
                               : Qt.rgba(1, 1, 1, 0.04)
                        border.color: root.currentTab === modelData.idx ? theme.accentColor : "transparent"
                        border.width: 1.5

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 6
                            spacing: 8

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22; height: 22
                                source: modelData.icon
                                fillMode: Image.PreserveAspectFit
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 34
                                text: i18n.t(modelData.key) !== modelData.key ? i18n.t(modelData.key) : modelData.fallback
                                color: root.currentTab === modelData.idx ? theme.textPrimary : theme.textMuted
                                font.pixelSize: 13
                                font.bold: root.currentTab === modelData.idx
                                elide: Text.ElideRight
                            }
                        }

                        // Badge alerte entretien sur l'onglet Entretiens
                        Rectangle {
                            visible: modelData.idx === 3 && ((dataMgr.maintData.stats.overdue_count || 0) + (dataMgr.maintData.stats.warning_count || 0) > 0)
                            width: 18; height: 18; radius: 9
                            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4
                            color: (dataMgr.maintData.stats.overdue_count || 0) > 0 ? theme.dangerColor : theme.warnColor
                            Text {
                                anchors.centerIn: parent
                                text: String((dataMgr.maintData.stats.overdue_count || 0) + (dataMgr.maintData.stats.warning_count || 0))
                                color: "#FFFFFF"; font.pixelSize: 10; font.bold: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: { root.currentTab = modelData.idx; }
                        }
                    }
                }
            }
        }

        // Panneau droit (vues chargees dynamiquement)
        Item {
            id: contentArea
            width: parent.width - sidebar.width
            height: parent.height

            Loader {
                id: viewLoader
                anchors.fill: parent
                source: {
                    if (root.currentTab === 0) return "views/DashboardView.qml";
                    if (root.currentTab === 1) return "views/FuelView.qml";
                    if (root.currentTab === 2) return "views/TripsView.qml";
                    if (root.currentTab === 3) return "views/MaintenanceView.qml";
                    if (root.currentTab === 4) return "views/StatsView.qml";
                    return "views/ToolsView.qml";
                }
                onLoaded: {
                    if (!item) return;
                    if (item.hasOwnProperty("appRoot")) item.appRoot = root;
                    if (item.hasOwnProperty("cfg"))     item.cfg = cfg;
                    if (item.hasOwnProperty("theme"))   item.theme = theme;
                    if (item.hasOwnProperty("i18n"))    item.i18n = i18n;
                    if (item.hasOwnProperty("bridge"))  item.bridge = bridge;
                    if (item.hasOwnProperty("dataMgr")) item.dataMgr = dataMgr;
                    if (item.hasOwnProperty("numPad"))  item.numPad = numPad;
                    if (item.hasOwnProperty("confirmDlg")) item.confirmDlg = confirmDlg;
                }
            }
        }
    }

    BigNumPad     { id: numPad;     theme: theme }
    ConfirmDialog { id: confirmDlg; theme: theme }
}
