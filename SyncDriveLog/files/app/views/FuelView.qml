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

    property bool showForm: false
    property real fOdo: 0
    property real fLiters: 0
    property real fPrice: 0
    property real fTotal: 0
    property bool fFull: true
    property bool fMissed: false
    property string fGrade: "SP95-E10"
    property string fNote: ""

    function t(k, fb) { return (i18n && i18n.t(k) !== k) ? i18n.t(k) : fb; }
    function curr() { return (dataMgr && dataMgr.settingsData.currency) ? dataMgr.settingsData.currency : "€"; }
    function udist() { return (dataMgr && dataMgr.settingsData.unit_distance) ? dataMgr.settingsData.unit_distance : "km"; }

    function openAddForm() {
        fOdo = Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0);
        fLiters = 0;
        fPrice = Number((dataMgr && dataMgr.fuelData.stats.last_price_l) || 0);
        fTotal = 0;
        fFull = true;
        fMissed = false;
        fGrade = (dataMgr && dataMgr.settingsData.default_fuel_grade) ? dataMgr.settingsData.default_fuel_grade : "SP95-E10";
        fNote = "";
        showForm = true;
    }

    function recalcFrom(changedField) {
        if (changedField === "liters") {
            if (fLiters > 0 && fPrice > 0) fTotal = Math.round(fLiters * fPrice * 100) / 100;
            else if (fLiters > 0 && fTotal > 0) fPrice = Math.round((fTotal / fLiters) * 1000) / 1000;
        } else if (changedField === "price") {
            if (fLiters > 0 && fPrice > 0) fTotal = Math.round(fLiters * fPrice * 100) / 100;
            else if (fTotal > 0 && fPrice > 0) fLiters = Math.round((fTotal / fPrice) * 100) / 100;
        } else if (changedField === "total") {
            if (fTotal > 0 && fLiters > 0) fPrice = Math.round((fTotal / fLiters) * 1000) / 1000;
            else if (fTotal > 0 && fPrice > 0) fLiters = Math.round((fTotal / fPrice) * 100) / 100;
        }
    }

    Component.onCompleted: {
        if (appRoot && appRoot.quickAddFuelRequested) {
            appRoot.quickAddFuelRequested = false;
            openAddForm();
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Bandeau haut stats + bouton Ajouter
        Rectangle {
            width: parent.width; height: 56; radius: 12
            color: theme ? theme.tileColor : "#122138"
            border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

            Row {
                anchors.fill: parent; anchors.margins: 8; spacing: 12

                Column {
                    width: parent.width - btnAddFuel.width - 12
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        property real avg: (dataMgr && dataMgr.fuelData.stats.avg_l100) ? Number(dataMgr.fuelData.stats.avg_l100) : 0
                        property real yc: (dataMgr && dataMgr.fuelData.stats.year_cost) ? Number(dataMgr.fuelData.stats.year_cost) : 0
                        text: t("nav_fuel", "Carburant") + "  •  " + (avg > 0 ? avg.toFixed(2) + " L/100" : "--")
                        color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 16; font.bold: true
                    }
                    Text {
                        property real yl: (dataMgr && dataMgr.fuelData.stats.year_liters) ? Number(dataMgr.fuelData.stats.year_liters) : 0
                        property real yc: (dataMgr && dataMgr.fuelData.stats.year_cost) ? Number(dataMgr.fuelData.stats.year_cost) : 0
                        text: t("year_total", "Année") + ": " + yl.toFixed(0) + " L  (" + yc.toFixed(2) + " " + curr() + ")"
                        color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12
                    }
                }

                Rectangle {
                    id: btnAddFuel
                    width: 132; height: 40; radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: theme ? theme.accentColor : "#2E9BFF"
                    Text { anchors.centerIn: parent; text: t("add_fuel", "+ Plein"); color: "#08121E"; font.pixelSize: 15; font.bold: true }
                    MouseArea { anchors.fill: parent; onClicked: { view.openAddForm(); } }
                }
            }
        }

        // Liste des pleins
        ListView {
            width: parent.width
            height: parent.height - 64
            clip: true
            spacing: 6
            model: (dataMgr && dataMgr.fuelData && dataMgr.fuelData.items) ? dataMgr.fuelData.items : []

            delegate: Rectangle {
                width: ListView.view.width
                height: 62
                radius: 10
                color: theme ? theme.tileColor : "#122138"
                border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

                Row {
                    anchors.fill: parent; anchors.margins: 10; spacing: 10

                    Column {
                        width: parent.width - badgeConso.width - delBtn.width - 20
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text {
                            text: modelData.date_iso + "   •   " + Math.round(modelData.odometer_km) + " " + udist() + "   •   " + modelData.fuel_grade
                            color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; width: parent.width
                        }
                        Text {
                            text: Number(modelData.liters).toFixed(2) + " L  ×  " + Number(modelData.price_per_liter).toFixed(3) + " = " + Number(modelData.total_cost).toFixed(2) + " " + curr() +
                                  (modelData.is_full_tank === 0 ? "  [Partiel]" : "") + (modelData.missed_previous === 1 ? "  [Préc. manqué]" : "") +
                                  (modelData.note !== "" ? ("  • " + modelData.note) : "")
                            color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width
                        }
                    }

                    Rectangle {
                        id: badgeConso
                        width: 86; height: 34; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: Number(modelData.l_per_100) > 0 ? Qt.rgba(0.18, 0.61, 1.0, 0.22) : Qt.rgba(1, 1, 1, 0.05)
                        border.color: Number(modelData.l_per_100) > 0 ? (theme ? theme.accentColor : "#2E9BFF") : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: Number(modelData.l_per_100) > 0 ? (Number(modelData.l_per_100).toFixed(2) + " L") : (modelData.is_full_tank === 0 ? "Partiel" : "--")
                            color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 12; font.bold: true
                        }
                    }

                    Rectangle {
                        id: delBtn
                        width: 36; height: 36; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(0.90, 0.30, 0.24, 0.22)
                        Text { anchors.centerIn: parent; text: "×"; color: theme ? theme.dangerColor : "#E74C3C"; font.pixelSize: 20; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (!confirmDlg || !dataMgr) return;
                                confirmDlg.open(t("delete", "Supprimer"), t("confirm_del_fuel", "Supprimer ce plein ?"), true, function() {
                                    dataMgr.sendCommand("DEL_FUEL", [String(modelData.id)]);
                                });
                            }
                        }
                    }
                }
            }
        }
    }

    // Modale ajout plein
    Rectangle {
        anchors.fill: parent
        visible: view.showForm
        color: Qt.rgba(0.03, 0.06, 0.11, 0.90)
        z: 30
        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 20
            height: parent.height - 16
            radius: 14
            color: theme ? theme.tileStrongColor : "#122138"
            border.color: theme ? theme.accentColor : "#2E9BFF"; border.width: 1.5

            Column {
                anchors.fill: parent; anchors.margins: 12; spacing: 10

                Text {
                    text: t("new_fuel", "Nouveau plein de carburant")
                    color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 18; font.bold: true
                }

                // 4 champs numeriques tactile -> BigNumPad
                Grid {
                    width: parent.width; columns: 2; rowSpacing: 8; columnSpacing: 10

                    // Odometre
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 58; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: t("odometer", "Odomètre") + " (" + udist() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: String(Math.round(view.fOdo)); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: t("odometer", "Odomètre"), unit: udist(), allowDecimal: false,
                                    value: view.fOdo > 0 ? String(Math.round(view.fOdo)) : "",
                                    suggestionLabel: "Dernier: " + Math.round(Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0)),
                                    suggestionValue: String(Math.round(Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0))),
                                    onAccept: function(v) { view.fOdo = v; }
                                });
                            }
                        }
                    }

                    // Litres
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 58; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: t("liters", "Litres (L)"); color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: view.fLiters > 0 ? view.fLiters.toFixed(2) : "0.00"; color: theme ? theme.accentColor : "#2E9BFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: t("liters", "Volume carburant"), unit: "L", allowDecimal: true,
                                    value: view.fLiters > 0 ? String(view.fLiters) : "",
                                    onAccept: function(v) { view.fLiters = v; view.recalcFrom("liters"); }
                                });
                            }
                        }
                    }

                    // Prix / L
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 58; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: t("price_l", "Prix / Litre") + " (" + curr() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: view.fPrice > 0 ? view.fPrice.toFixed(3) : "0.000"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: t("price_l", "Prix au litre"), unit: curr() + "/L", allowDecimal: true,
                                    value: view.fPrice > 0 ? String(view.fPrice) : "",
                                    onAccept: function(v) { view.fPrice = v; view.recalcFrom("price"); }
                                });
                            }
                        }
                    }

                    // Total
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 58; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: t("total_cost", "Total payé") + " (" + curr() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: view.fTotal > 0 ? view.fTotal.toFixed(2) : "0.00"; color: theme ? theme.okColor : "#2ECC71"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: t("total_cost", "Total payé"), unit: curr(), allowDecimal: true,
                                    value: view.fTotal > 0 ? String(view.fTotal) : "",
                                    onAccept: function(v) { view.fTotal = v; view.recalcFrom("total"); }
                                });
                            }
                        }
                    }
                }

                // Type carburant
                QuickTagsBar {
                    width: parent.width
                    theme: view.theme
                    options: ["SP95-E10", "SP98", "SP95", "E85", "Diesel"]
                    selectedValue: view.fGrade
                    onSelected: { view.fGrade = val; }
                }

                // Options Plein complet / Oublie
                Row {
                    width: parent.width; height: 42; spacing: 10

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 42; radius: 10
                        color: view.fFull ? Qt.rgba(0.18, 0.80, 0.44, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                        border.color: view.fFull ? (theme ? theme.okColor : "#2ECC71") : (theme ? theme.borderColor : "#2D476B"); border.width: 1.5
                        Text { anchors.centerIn: parent; text: view.fFull ? "✓ Plein complet" : "Appoint partiel"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.fFull = !view.fFull; } }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 42; radius: 10
                        color: view.fMissed ? Qt.rgba(0.95, 0.61, 0.07, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                        border.color: view.fMissed ? (theme ? theme.warnColor : "#F39C12") : (theme ? theme.borderColor : "#2D476B"); border.width: 1.5
                        Text { anchors.centerIn: parent; text: view.fMissed ? "⚠ Plein préc. oublié" : "Suite normale"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.fMissed = !view.fMissed; } }
                    }
                }

                // Notes rapides (sans clavier obligatoire)
                QuickTagsBar {
                    width: parent.width
                    theme: view.theme
                    options: ["Station", "Supermarché", "Autoroute", "Trajet"]
                    selectedValue: view.fNote
                    onSelected: { view.fNote = (view.fNote === val) ? "" : val; }
                }

                // Boutons Annuler / Valider
                Row {
                    width: parent.width; height: 48; spacing: 12
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.10); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Text { anchors.centerIn: parent; text: t("cancel", "Annuler"); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 15; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.showForm = false; } }
                    }
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10
                        color: (view.fOdo > 0 && view.fLiters > 0) ? (theme ? theme.okColor : "#2ECC71") : Qt.rgba(1,1,1,0.15)
                        Text { anchors.centerIn: parent; text: t("save", "Enregistrer"); color: "#08121E"; font.pixelSize: 15; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (view.fOdo <= 0 || view.fLiters <= 0 || !dataMgr) return;
                                dataMgr.sendCommand("ADD_FUEL", [
                                    "",
                                    String(view.fOdo),
                                    String(view.fLiters),
                                    String(view.fPrice),
                                    String(view.fTotal),
                                    view.fFull ? "1" : "0",
                                    view.fMissed ? "1" : "0",
                                    view.fGrade,
                                    view.fNote
                                ]);
                                view.showForm = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
