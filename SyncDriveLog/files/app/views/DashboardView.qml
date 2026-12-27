import QtQuick 2.6

Item {
    id: view
    anchors.fill: parent

    property var appRoot: null
    property var cfg: null
    property var theme: null
    property var i18n: null
    property var bridge: null
    property var dataMgr: null
    property var numPad: null
    property var confirmDlg: null

    function t(k, fb) { return (i18n && i18n.t(k) !== k) ? i18n.t(k) : fb; }
    function curr() { return (dataMgr && dataMgr.settingsData.currency) ? dataMgr.settingsData.currency : "€"; }
    function udist() { return (dataMgr && dataMgr.settingsData.unit_distance) ? dataMgr.settingsData.unit_distance : "km"; }

    function nextMaintInfo() {
        if (!dataMgr || !dataMgr.maintData || !dataMgr.maintData.rules) return { text: "-", level: "UNSET" };
        var rules = dataMgr.maintData.rules;
        var best = null;
        for (var i = 0; i < rules.length; i++) {
            var r = rules[i];
            if (r.status === "OVERDUE") return { text: r.title, level: "OVERDUE", r: r };
            if (r.status === "WARNING" && (!best || best.status !== "WARNING")) best = r;
            else if (r.status === "OK" && !best) best = r;
        }
        if (best) return { text: best.title, level: best.status, r: best };
        return { text: t("maint_to_calibrate", "À calibrer"), level: "UNSET" };
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10

        // Bandeau vehicule + odometre cliquable
        Rectangle {
            width: parent.width
            height: 62
            radius: 12
            color: theme ? theme.tileColor : "#122138"
            border.color: theme ? theme.borderColor : "#2D476B"
            border.width: 1

            Row {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 10

                Column {
                    width: parent.width - odoBox.width - tempPill.width - 20
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: (dataMgr && dataMgr.settingsData.vehicle_name) ? dataMgr.settingsData.vehicle_name : "Ford SYNC 3"
                        color: theme ? theme.textPrimary : "#FFFFFF"
                        font.pixelSize: 18
                        font.bold: true
                        elide: Text.ElideRight
                        width: parent.width
                    }
                    Text {
                        text: {
                            var v = (dataMgr && dataMgr.settingsData.vin) ? dataMgr.settingsData.vin : "";
                            var fl = (bridge && bridge.fuelLevelPct > 0) ? ("  •  Fuel: " + Math.round(bridge.fuelLevelPct) + "%") : "";
                            return (v !== "" ? ("VIN: " + v) : "SyncDriveLog") + fl;
                        }
                        color: theme ? theme.textMuted : "#9BB0C9"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                Rectangle {
                    id: tempPill
                    visible: bridge && bridge.outsideTempAvailable
                    width: visible ? 64 : 0
                    height: 38
                    radius: 9
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(1, 1, 1, 0.08)
                    border.color: theme ? theme.borderColor : "#2D476B"
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: bridge ? (Math.round(bridge.outsideTemp) + "°") : ""
                        color: theme ? theme.textPrimary : "#FFFFFF"
                        font.pixelSize: 15
                        font.bold: true
                    }
                }

                Rectangle {
                    id: odoBox
                    width: 186
                    height: 44
                    radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: theme ? theme.hexToRgba(theme.accentHex, 0.20) : "#1A3558"
                    border.color: theme ? theme.accentColor : "#2E9BFF"
                    border.width: 1.5

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: String(Math.round(Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0)))
                            color: theme ? theme.textPrimary : "#FFFFFF"
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Text {
                            anchors.baseline: parent.children[0].baseline
                            text: udist()
                            color: theme ? theme.accentColor : "#2E9BFF"
                            font.pixelSize: 13
                            font.bold: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (!numPad || !dataMgr) return;
                            numPad.open({
                                title: t("odometer", "Odomètre actuel"),
                                unit: udist(),
                                allowDecimal: false,
                                value: String(Math.round(Number(dataMgr.dashboardData.odometer_km || 0))),
                                onAccept: function(v) {
                                    dataMgr.sendCommand("SET_SETTING", ["last_odometer_km", String(v)]);
                                }
                            });
                        }
                    }
                }
            }
        }

        // Grille 2x2 KPI
        Grid {
            width: parent.width
            height: parent.height - 62 - 58 - 20
            columns: 2
            rowSpacing: 10
            columnSpacing: 10

            // KPI 1 : Conso moyenne
            Rectangle {
                width: (parent.width - 10) / 2
                height: (parent.height - 10) / 2
                radius: 12
                color: theme ? theme.tileColor : "#122138"
                border.color: theme ? theme.borderColor : "#2D476B"
                border.width: 1

                Column {
                    anchors.fill: parent; anchors.margins: 12; spacing: 4
                    Text { text: t("avg_conso", "Conso moyenne"); color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 13 }
                    Text {
                        property real avg: (dataMgr && dataMgr.fuelData.stats.avg_l100) ? Number(dataMgr.fuelData.stats.avg_l100) : 0
                        text: avg > 0 ? (avg.toFixed(2) + " L/100") : "-- L/100"
                        color: theme ? theme.accentColor : "#2E9BFF"
                        font.pixelSize: 24; font.bold: true
                    }
                    Text {
                        property real lst: (dataMgr && dataMgr.fuelData.stats.last_l100) ? Number(dataMgr.fuelData.stats.last_l100) : 0
                        text: lst > 0 ? (t("last_fill", "Dernier") + ": " + lst.toFixed(2) + " L/100") : (t("fills_count", "Pleins") + ": " + ((dataMgr && dataMgr.fuelData.stats.total_fills) || 0))
                        color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { if (appRoot) appRoot.currentTab = 1; } }
            }

            // KPI 2 : Cout / 100
            Rectangle {
                width: (parent.width - 10) / 2
                height: (parent.height - 10) / 2
                radius: 12
                color: theme ? theme.tileColor : "#122138"
                border.color: theme ? theme.borderColor : "#2D476B"
                border.width: 1

                Column {
                    anchors.fill: parent; anchors.margins: 12; spacing: 4
                    Text { text: t("cost_per_100", "Coût carburant / 100 km"); color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 13 }
                    Text {
                        property real c100: (dataMgr && dataMgr.fuelData.stats.fuel_cost_per_100) ? Number(dataMgr.fuelData.stats.fuel_cost_per_100) : 0
                        text: c100 > 0 ? (c100.toFixed(2) + " " + curr()) : ("-- " + curr())
                        color: theme ? theme.textPrimary : "#FFFFFF"
                        font.pixelSize: 24; font.bold: true
                    }
                    Text {
                        property real lp: (dataMgr && dataMgr.fuelData.stats.last_price_l) ? Number(dataMgr.fuelData.stats.last_price_l) : 0
                        text: lp > 0 ? (t("last_price", "Prix/L") + ": " + lp.toFixed(3) + " " + curr()) : (t("year_total", "Année") + ": " + (((dataMgr && dataMgr.fuelData.stats.year_cost) || 0).toFixed(0)) + " " + curr())
                        color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { if (appRoot) appRoot.currentTab = 4; } }
            }

            // KPI 3 : Trajets du mois
            Rectangle {
                width: (parent.width - 10) / 2
                height: (parent.height - 10) / 2
                radius: 12
                color: theme ? theme.tileColor : "#122138"
                border.color: theme ? theme.borderColor : "#2D476B"
                border.width: 1

                Column {
                    anchors.fill: parent; anchors.margins: 12; spacing: 4
                    Text { text: t("month_trips", "Trajets du mois"); color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 13 }
                    Text {
                        property real mkm: (dataMgr && dataMgr.tripsData.stats.month_km) ? Number(dataMgr.tripsData.stats.month_km) : 0
                        text: mkm.toFixed(0) + " " + udist()
                        color: theme ? theme.textPrimary : "#FFFFFF"
                        font.pixelSize: 24; font.bold: true
                    }
                    Text {
                        property real mtot: (dataMgr && dataMgr.tripsData.stats.month_total_cost) ? Number(dataMgr.tripsData.stats.month_total_cost) : 0
                        property real mtol: (dataMgr && dataMgr.tripsData.stats.month_tolls_cost) ? Number(dataMgr.tripsData.stats.month_tolls_cost) : 0
                        text: t("total", "Total") + ": " + mtot.toFixed(2) + " " + curr() + " (" + t("tolls", "péages") + " " + mtol.toFixed(2) + ")"
                        color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { if (appRoot) appRoot.currentTab = 2; } }
            }

            // KPI 4 : Entretiens
            Rectangle {
                width: (parent.width - 10) / 2
                height: (parent.height - 10) / 2
                radius: 12
                color: theme ? theme.tileColor : "#122138"
                property var info: view.nextMaintInfo()
                border.color: {
                    if (info.level === "OVERDUE") return theme ? theme.dangerColor : "#E74C3C";
                    if (info.level === "WARNING") return theme ? theme.warnColor : "#F39C12";
                    if (info.level === "OK")      return theme ? theme.okColor : "#2ECC71";
                    return theme ? theme.borderColor : "#2D476B";
                }
                border.width: (info.level === "OVERDUE" || info.level === "WARNING") ? 2 : 1

                Column {
                    anchors.fill: parent; anchors.margins: 12; spacing: 4
                    Text { text: t("maintenance", "Prochain entretien"); color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 13 }
                    Text {
                        width: parent.width
                        text: parent.parent.info.text
                        color: {
                            if (parent.parent.info.level === "OVERDUE") return theme ? theme.dangerColor : "#E74C3C";
                            if (parent.parent.info.level === "WARNING") return theme ? theme.warnColor : "#F39C12";
                            return theme ? theme.textPrimary : "#FFFFFF";
                        }
                        font.pixelSize: 18; font.bold: true; elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: {
                            var r = parent.parent.info.r;
                            if (!r) return t("tap_to_setup", "Appuyer pour configurer");
                            var parts = [];
                            if (r.remaining_km < 999990) parts.push(r.remaining_km + " " + udist());
                            if (r.remaining_days < 999990) parts.push(r.remaining_days + " j");
                            return parts.length > 0 ? (t("remaining", "Reste") + " " + parts.join(" / ")) : "OK";
                        }
                        color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12; elide: Text.ElideRight
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { if (appRoot) appRoot.currentTab = 3; } }
            }
        }

        // 3 gros boutons d'action directe
        Row {
            width: parent.width
            height: 58
            spacing: 10

            Rectangle {
                width: (parent.width - 20) / 3
                height: 58; radius: 12
                color: theme ? theme.accentColor : "#2E9BFF"
                Text { anchors.centerIn: parent; text: t("add_fuel", "+ Plein"); color: "#08121E"; font.pixelSize: 16; font.bold: true }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (appRoot) { appRoot.quickAddFuelRequested = true; appRoot.currentTab = 1; }
                    }
                }
            }

            Rectangle {
                width: (parent.width - 20) / 3
                height: 58; radius: 12
                color: theme ? theme.okColor : "#2ECC71"
                Text { anchors.centerIn: parent; text: t("add_trip", "+ Trajet"); color: "#08121E"; font.pixelSize: 16; font.bold: true }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (appRoot) { appRoot.quickAddTripRequested = true; appRoot.currentTab = 2; }
                    }
                }
            }

            Rectangle {
                width: (parent.width - 20) / 3
                height: 58; radius: 12
                color: theme ? theme.warnColor : "#F39C12"
                Text { anchors.centerIn: parent; text: t("add_maint", "+ Entretien"); color: "#08121E"; font.pixelSize: 16; font.bold: true }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (appRoot) { appRoot.quickAddMaintRequested = true; appRoot.currentTab = 3; }
                    }
                }
            }
        }
    }
}
