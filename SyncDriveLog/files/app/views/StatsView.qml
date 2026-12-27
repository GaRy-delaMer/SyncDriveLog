import QtQuick 2.6
import "../components"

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

    function curr() { return (dataMgr && dataMgr.settingsData.currency) ? dataMgr.settingsData.currency : "€"; }

    function consoSeries() {
        var items = (dataMgr && dataMgr.fuelData && dataMgr.fuelData.items) ? dataMgr.fuelData.items : [];
        var out = [];
        for (var i = items.length - 1; i >= 0; i--) {
            var it = items[i];
            if (Number(it.l_per_100) > 0) {
                var lbl = (it.date_iso || "").substr(5, 5);
                out.push({ label: lbl, value: Number(it.l_per_100) });
                if (out.length > 10) out.shift();
            }
        }
        return out;
    }

    function priceSeries() {
        var items = (dataMgr && dataMgr.fuelData && dataMgr.fuelData.items) ? dataMgr.fuelData.items : [];
        var out = [];
        for (var i = items.length - 1; i >= 0; i--) {
            var it = items[i];
            if (Number(it.price_per_liter) > 0) {
                var lbl = (it.date_iso || "").substr(5, 5);
                out.push({ label: lbl, value: Number(it.price_per_liter) });
                if (out.length > 10) out.shift();
            }
        }
        return out;
    }

    function tripTypeBreakdown() {
        var items = (dataMgr && dataMgr.tripsData && dataMgr.tripsData.items) ? dataMgr.tripsData.items : [];
        var map = {};
        var totalKm = 0;
        for (var i = 0; i < items.length; i++) {
            var tp = items[i].trip_type || "Perso";
            var km = Number(items[i].distance_km || 0);
            map[tp] = (map[tp] || 0) + km;
            totalKm += km;
        }
        var res = [];
        for (var k in map) {
            if (map.hasOwnProperty(k)) {
                res.push({ label: k, km: map[k], pct: totalKm > 0 ? (map[k] / totalKm) : 0 });
            }
        }
        res.sort(function(a, b) { return b.km - a.km; });
        return res;
    }

    readonly property real yFuel: (dataMgr && dataMgr.fuelData.stats.year_cost) ? Number(dataMgr.fuelData.stats.year_cost) : 0
    readonly property real yTolls: (dataMgr && dataMgr.tripsData.stats.year_tolls_cost) ? Number(dataMgr.tripsData.stats.year_tolls_cost) : 0
    readonly property real yMaint: (dataMgr && dataMgr.maintData.stats.year_cost) ? Number(dataMgr.maintData.stats.year_cost) : 0
    readonly property real yTotal: yFuel + yTolls + yMaint

    Grid {
        anchors.fill: parent
        anchors.margins: 10
        columns: 2
        rowSpacing: 10
        columnSpacing: 10

        // Graphique 1 : Evolution Conso L/100
        Rectangle {
            width: (parent.width - 10) / 2
            height: (parent.height - 10) / 2
            radius: 12
            color: theme ? theme.tileColor : "#122138"
            border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

            Column {
                anchors.fill: parent; anchors.margins: 10; spacing: 4
                Row {
                    width: parent.width
                    Text { width: parent.width - 90; text: "Évolution L/100 km"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }
                    Text { width: 90; horizontalAlignment: Text.AlignRight; text: "Moy: " + Number((dataMgr && dataMgr.fuelData.stats.avg_l100) || 0).toFixed(2); color: theme ? theme.warnColor : "#F39C12"; font.pixelSize: 11; font.bold: true }
                }
                MiniBarChart {
                    width: parent.width
                    height: parent.height - 24
                    theme: view.theme
                    values: view.consoSeries()
                    avgValue: Number((dataMgr && dataMgr.fuelData.stats.avg_l100) || 0)
                    barColor: theme ? theme.accentColor : "#2E9BFF"
                }
            }
        }

        // Graphique 2 : Evolution Prix au Litre
        Rectangle {
            width: (parent.width - 10) / 2
            height: (parent.height - 10) / 2
            radius: 12
            color: theme ? theme.tileColor : "#122138"
            border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

            Column {
                anchors.fill: parent; anchors.margins: 10; spacing: 4
                Row {
                    width: parent.width
                    Text { width: parent.width - 90; text: "Prix / Litre (" + curr() + ")"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }
                    Text { width: 90; horizontalAlignment: Text.AlignRight; text: "Moy: " + Number((dataMgr && dataMgr.fuelData.stats.avg_price_l) || 0).toFixed(3); color: theme ? theme.okColor : "#2ECC71"; font.pixelSize: 11; font.bold: true }
                }
                MiniBarChart {
                    width: parent.width
                    height: parent.height - 24
                    theme: view.theme
                    values: view.priceSeries()
                    avgValue: Number((dataMgr && dataMgr.fuelData.stats.avg_price_l) || 0)
                    barColor: theme ? theme.okColor : "#2ECC71"
                }
            }
        }

        // Graphique 3 : Repartition Couts Annuels (Carburant / Peages / Entretiens)
        Rectangle {
            width: (parent.width - 10) / 2
            height: (parent.height - 10) / 2
            radius: 12
            color: theme ? theme.tileColor : "#122138"
            border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

            Column {
                anchors.fill: parent; anchors.margins: 10; spacing: 8
                Row {
                    width: parent.width
                    Text { width: parent.width - 100; text: "Coûts de l'année"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }
                    Text { width: 100; horizontalAlignment: Text.AlignRight; text: view.yTotal.toFixed(0) + " " + curr(); color: theme ? theme.accentColor : "#2E9BFF"; font.pixelSize: 13; font.bold: true }
                }

                // Barre empilee
                Rectangle {
                    width: parent.width; height: 18; radius: 6; color: Qt.rgba(1, 1, 1, 0.08); clip: true
                    Row {
                        anchors.fill: parent
                        Rectangle { height: parent.height; width: view.yTotal > 0 ? parent.width * (view.yFuel / view.yTotal) : 0; color: theme ? theme.accentColor : "#2E9BFF" }
                        Rectangle { height: parent.height; width: view.yTotal > 0 ? parent.width * (view.yTolls / view.yTotal) : 0; color: theme ? theme.warnColor : "#F39C12" }
                        Rectangle { height: parent.height; width: view.yTotal > 0 ? parent.width * (view.yMaint / view.yTotal) : 0; color: theme ? theme.dangerColor : "#E74C3C" }
                    }
                }

                Repeater {
                    model: [
                        { label: "Carburant",      val: view.yFuel,  col: theme ? theme.accentColor : "#2E9BFF" },
                        { label: "Péages & Ponts", val: view.yTolls, col: theme ? theme.warnColor : "#F39C12" },
                        { label: "Entretiens",     val: view.yMaint, col: theme ? theme.dangerColor : "#E74C3C" }
                    ]
                    delegate: Row {
                        width: parent.width; spacing: 8
                        Rectangle { width: 10; height: 10; radius: 3; anchors.verticalCenter: parent.verticalCenter; color: modelData.col }
                        Text { width: parent.width - 110; text: modelData.label; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 12 }
                        Text {
                            width: 90; horizontalAlignment: Text.AlignRight
                            text: modelData.val.toFixed(0) + " " + curr() + " (" + (view.yTotal > 0 ? Math.round((modelData.val / view.yTotal) * 100) : 0) + "%)"
                            color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11; font.bold: true
                        }
                    }
                }
            }
        }

        // Graphique 4 : Repartition Trajets par type
        Rectangle {
            width: (parent.width - 10) / 2
            height: (parent.height - 10) / 2
            radius: 12
            color: theme ? theme.tileColor : "#122138"
            border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

            Column {
                anchors.fill: parent; anchors.margins: 10; spacing: 7
                Text { text: "Trajets par catégorie"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }

                Repeater {
                    model: view.tripTypeBreakdown()
                    delegate: Column {
                        width: parent.width; spacing: 2
                        visible: index < 4
                        Row {
                            width: parent.width
                            Text { width: parent.width - 90; text: modelData.label; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 11 }
                            Text { width: 90; horizontalAlignment: Text.AlignRight; text: modelData.km.toFixed(0) + " km (" + Math.round(modelData.pct * 100) + "%)"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                        }
                        Rectangle {
                            width: parent.width; height: 7; radius: 3; color: Qt.rgba(1, 1, 1, 0.10)
                            Rectangle { width: parent.width * modelData.pct; height: parent.height; radius: 3; color: theme ? theme.okColor : "#2ECC71" }
                        }
                    }
                }
            }
        }
    }
}
