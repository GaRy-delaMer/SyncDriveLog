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

    property string typeFilter: "Tous"
    property bool showForm: false
    property bool showTollPopup: false

    property real tStartOdo: 0
    property real tDistance: 0
    property int tDurationMin: 0
    property string tType: "Perso"
    property string tSource: "manual"
    property string tStartIso: ""
    property var tExpenses: []

    property string pCat: "Péage"
    property string pLabel: "Pont de Millau"
    property real pAmount: 0
    property bool pSaveFav: true

    function t(k, fb) { return (i18n && i18n.t(k) !== k) ? i18n.t(k) : fb; }
    function curr() { return (dataMgr && dataMgr.settingsData.currency) ? dataMgr.settingsData.currency : "€"; }
    function udist() { return (dataMgr && dataMgr.settingsData.unit_distance) ? dataMgr.settingsData.unit_distance : "km"; }

    function openManualForm(prefillDist, prefillDur, prefillStartIso, src) {
        tStartOdo = Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0);
        tDistance = prefillDist || 0;
        tDurationMin = prefillDur || 0;
        tStartIso = prefillStartIso || "";
        tSource = src || "manual";
        tType = "Perso";
        tExpenses = [];
        showForm = true;
    }

    function addPendingExpense(cat, lbl, amt) {
        if (amt <= 0) return;
        var arr = tExpenses.slice(0);
        arr.push({ category: cat, label: lbl, amount: amt });
        tExpenses = arr;
    }

    function removePendingExpense(idx) {
        var arr = [];
        for (var i = 0; i < tExpenses.length; i++) {
            if (i !== idx) arr.push(tExpenses[i]);
        }
        tExpenses = arr;
    }

    function pendingTollsSum() {
        var s = 0;
        for (var i = 0; i < tExpenses.length; i++) s += Number(tExpenses[i].amount || 0);
        return s;
    }

    function filteredTrips() {
        var src = (dataMgr && dataMgr.tripsData && dataMgr.tripsData.items) ? dataMgr.tripsData.items : [];
        if (typeFilter === "Tous") return src;
        var out = [];
        for (var i = 0; i < src.length; i++) {
            if (src[i].trip_type === typeFilter) out.push(src[i]);
        }
        return out;
    }

    Component.onCompleted: {
        if (appRoot && appRoot.quickAddTripRequested) {
            appRoot.quickAddTripRequested = false;
            openManualForm(0, 0, "", "manual");
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Bandeau Trajet en direct + bouton Nouveau
        Rectangle {
            width: parent.width; height: 56; radius: 12
            color: (bridge && bridge.liveTripActive) ? Qt.rgba(0.18, 0.80, 0.44, 0.22) : (theme ? theme.tileColor : "#122138")
            border.color: (bridge && bridge.liveTripActive) ? (theme ? theme.okColor : "#2ECC71") : (theme ? theme.borderColor : "#2D476B")
            border.width: 1.5

            Row {
                anchors.fill: parent; anchors.margins: 8; spacing: 8

                Column {
                    width: parent.width - btnLive.width - btnAddTrip.width - 16
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: (bridge && bridge.liveTripActive)
                              ? ("● En cours : " + bridge.liveDistanceKm.toFixed(1) + " " + udist() + "  (" + Math.floor(bridge.liveElapsedSec / 60) + " min)")
                              : (t("nav_trips", "Trajets") + "  •  " + Number((dataMgr && dataMgr.tripsData.stats.month_km) || 0).toFixed(0) + " " + udist() + " / mois")
                        color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight; width: parent.width
                    }
                    Text {
                        text: (bridge && bridge.liveTripActive)
                              ? ("Vitesse: " + Math.round(bridge.vehicleSpeedKmh) + " km/h  •  GPS Fix: " + bridge.gpsFixType)
                              : (t("tolls", "Péages année") + ": " + Number((dataMgr && dataMgr.tripsData.stats.year_tolls_cost) || 0).toFixed(2) + " " + curr())
                        color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width
                    }
                }

                Rectangle {
                    id: btnLive
                    width: 130; height: 40; radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: (bridge && bridge.liveTripActive) ? (theme ? theme.dangerColor : "#E74C3C") : Qt.rgba(0.18, 0.80, 0.44, 0.25)
                    border.color: (bridge && bridge.liveTripActive) ? (theme ? theme.dangerColor : "#E74C3C") : (theme ? theme.okColor : "#2ECC71")
                    border.width: 1.5
                    Text {
                        anchors.centerIn: parent
                        text: (bridge && bridge.liveTripActive) ? "Terminer" : "▶ Direct"
                        color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 14; font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (!bridge) return;
                            if (!bridge.liveTripActive) {
                                var odo = Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0);
                                bridge.startLiveTrip(odo, "");
                            } else {
                                var d = Math.round(bridge.liveDistanceKm * 10) / 10;
                                var mins = Math.max(1, Math.round(bridge.liveElapsedSec / 60));
                                bridge.stopLiveTrip();
                                view.openManualForm(d, mins, bridge.liveStartIso, "live");
                            }
                        }
                    }
                }

                Rectangle {
                    id: btnAddTrip
                    width: 112; height: 40; radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: theme ? theme.accentColor : "#2E9BFF"
                    Text { anchors.centerIn: parent; text: t("add_trip", "+ Trajet"); color: "#08121E"; font.pixelSize: 14; font.bold: true }
                    MouseArea { anchors.fill: parent; onClicked: { view.openManualForm(0, 0, "", "manual"); } }
                }
            }
        }

        // Filtres type de trajet
        QuickTagsBar {
            width: parent.width
            theme: view.theme
            options: ["Tous", "Travail", "Perso", "Autoroute", "Loisir", "Sport"]
            selectedValue: view.typeFilter
            onSelected: { view.typeFilter = val; }
        }

        // Liste trajets
        ListView {
            width: parent.width
            height: parent.height - 56 - 44 - 16
            clip: true
            spacing: 6
            model: view.filteredTrips()

            delegate: Rectangle {
                width: ListView.view.width
                height: 68
                radius: 10
                color: theme ? theme.tileColor : "#122138"
                border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

                Row {
                    anchors.fill: parent; anchors.margins: 10; spacing: 8

                    Column {
                        width: parent.width - costCol.width - delTBtn.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text {
                            text: modelData.start_iso + "  •  " + modelData.trip_type + "  •  " + Number(modelData.distance_km).toFixed(1) + " " + udist() +
                                  (modelData.duration_min > 0 ? (" (" + modelData.duration_min + " min)") : "")
                            color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; width: parent.width
                        }
                        Text {
                            text: {
                                var ex = modelData.expenses || [];
                                if (ex.length === 0) return "Carburant est.: " + Number(modelData.fuel_cost_est).toFixed(2) + " " + curr() + (modelData.note !== "" ? ("  • " + modelData.note) : "");
                                var names = [];
                                for (var i = 0; i < ex.length; i++) names.push(ex[i].label + " (" + Number(ex[i].amount).toFixed(2) + curr() + ")");
                                return "Péages: " + names.join(", ");
                            }
                            color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width
                        }
                    }

                    Column {
                        id: costCol
                        width: 90
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            width: parent.width; horizontalAlignment: Text.AlignRight
                            text: Number(modelData.total_cost).toFixed(2) + " " + curr()
                            color: theme ? theme.accentColor : "#2E9BFF"; font.pixelSize: 15; font.bold: true
                        }
                        Text {
                            width: parent.width; horizontalAlignment: Text.AlignRight
                            text: Number(modelData.tolls_total) > 0 ? ("dont " + Number(modelData.tolls_total).toFixed(2) + " péage") : "carburant"
                            color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 10
                        }
                    }

                    Rectangle {
                        id: delTBtn
                        width: 36; height: 36; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(0.90, 0.30, 0.24, 0.22)
                        Text { anchors.centerIn: parent; text: "×"; color: theme ? theme.dangerColor : "#E74C3C"; font.pixelSize: 20; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                confirmDlg.open(t("delete", "Supprimer"), t("confirm_del_trip", "Supprimer ce trajet et ses péages ?"), true, function() {
                                    dataMgr.sendCommand("DEL_TRIP", [String(modelData.id)]);
                                });
                            }
                        }
                    }
                }
            }
        }
    }

    // Modale ajout trajet + peages/ponts empilables
    Rectangle {
        anchors.fill: parent
        visible: view.showForm
        color: Qt.rgba(0.03, 0.06, 0.11, 0.90)
        z: 30
        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 18
            height: parent.height - 12
            radius: 14
            color: theme ? theme.tileStrongColor : "#122138"
            border.color: theme ? theme.okColor : "#2ECC71"; border.width: 1.5

            Column {
                anchors.fill: parent; anchors.margins: 12; spacing: 8

                Row {
                    width: parent.width
                    Text { width: parent.width - 130; text: t("new_trip", "Nouveau trajet"); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 17; font.bold: true }
                    Text { width: 130; horizontalAlignment: Text.AlignRight; text: "Péages: " + view.pendingTollsSum().toFixed(2) + " " + curr(); color: theme ? theme.warnColor : "#F39C12"; font.pixelSize: 14; font.bold: true }
                }

                // Distance + Duree
                Row {
                    width: parent.width; spacing: 10
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 54; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: t("distance", "Distance") + " (" + udist() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: view.tDistance > 0 ? view.tDistance.toFixed(1) : "0.0"; color: theme ? theme.okColor : "#2ECC71"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: t("distance", "Distance parcourue"), unit: udist(), allowDecimal: true,
                                    value: view.tDistance > 0 ? String(view.tDistance) : "",
                                    onAccept: function(v) { view.tDistance = v; }
                                });
                            }
                        }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 54; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: t("duration", "Durée (minutes)"); color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: String(view.tDurationMin) + " min"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: t("duration", "Durée du trajet"), unit: "min", allowDecimal: false,
                                    value: view.tDurationMin > 0 ? String(view.tDurationMin) : "",
                                    onAccept: function(v) { view.tDurationMin = Math.round(v); }
                                });
                            }
                        }
                    }
                }

                // Type trajet
                QuickTagsBar {
                    width: parent.width; theme: view.theme
                    options: ["Travail", "Perso", "Autoroute", "Loisir", "Sport"]
                    selectedValue: view.tType
                    onSelected: { view.tType = val; }
                }

                // Favoris peages 1-tap + bouton + Peage/Pont
                Rectangle {
                    width: parent.width; height: 118; radius: 10
                    color: Qt.rgba(0, 0, 0, 0.24); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1

                    Column {
                        anchors.fill: parent; anchors.margins: 8; spacing: 6

                        Row {
                            width: parent.width; spacing: 8
                            Image { width: 20; height: 20; source: "../assets/toll.png"; anchors.verticalCenter: parent.verticalCenter }
                            Text { width: parent.width - 170; text: "Péages, Ponts & Frais"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle {
                                width: 136; height: 30; radius: 8
                                color: theme ? theme.warnColor : "#F39C12"
                                Text { anchors.centerIn: parent; text: "+ Péage / Pont"; color: "#08121E"; font.pixelSize: 12; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        view.pCat = "Péage";
                                        view.pLabel = "Pont de Millau";
                                        view.pAmount = 0;
                                        view.pSaveFav = true;
                                        view.showTollPopup = true;
                                    }
                                }
                            }
                        }

                        // Favoris rapides 1-tap
                        Flickable {
                            width: parent.width; height: 34; contentWidth: favRow.width; clip: true
                            Row {
                                id: favRow; spacing: 6
                                Repeater {
                                    model: (dataMgr && dataMgr.tripsData && dataMgr.tripsData.toll_favorites) ? dataMgr.tripsData.toll_favorites : []
                                    delegate: Rectangle {
                                        height: 32; width: favTxt.implicitWidth + 18; radius: 16
                                        color: Qt.rgba(0.95, 0.61, 0.07, 0.20); border.color: theme ? theme.warnColor : "#F39C12"; border.width: 1
                                        Text { id: favTxt; anchors.centerIn: parent; text: "+ " + modelData.label + " (" + Number(modelData.default_amount).toFixed(2) + curr() + ")"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: { view.addPendingExpense(modelData.category, modelData.label, Number(modelData.default_amount)); }
                                        }
                                    }
                                }
                            }
                        }

                        // Frais deja ajoutes sur ce trajet
                        Flickable {
                            width: parent.width; height: 30; contentWidth: addedRow.width; clip: true
                            Row {
                                id: addedRow; spacing: 6
                                Repeater {
                                    model: view.tExpenses
                                    delegate: Rectangle {
                                        height: 28; width: addTxt.implicitWidth + 18; radius: 6
                                        color: Qt.rgba(1, 1, 1, 0.12)
                                        Text { id: addTxt; anchors.centerIn: parent; text: modelData.label + " " + Number(modelData.amount).toFixed(2) + curr() + " ×"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 11 }
                                        MouseArea { anchors.fill: parent; onClicked: { view.removePendingExpense(index); } }
                                    }
                                }
                            }
                        }
                    }
                }

                // Boutons Annuler / Enregistrer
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
                        color: view.tDistance > 0 ? (theme ? theme.okColor : "#2ECC71") : Qt.rgba(1,1,1,0.15)
                        Text { anchors.centerIn: parent; text: t("save", "Enregistrer"); color: "#08121E"; font.pixelSize: 15; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (view.tDistance <= 0 || !dataMgr) return;
                                var endOdo = (view.tStartOdo > 0) ? (view.tStartOdo + view.tDistance) : 0;
                                var expParts = [];
                                for (var i = 0; i < view.tExpenses.length; i++) {
                                    var ex = view.tExpenses[i];
                                    expParts.push(dataMgr.cleanField(ex.category) + "~" + dataMgr.cleanField(ex.label) + "~" + String(ex.amount));
                                }
                                dataMgr.sendCommand("ADD_TRIP", [
                                    view.tStartIso, "", String(view.tStartOdo), String(endOdo),
                                    String(view.tDistance), String(view.tDurationMin),
                                    view.tType, view.tSource, "", expParts.join(";")
                                ]);
                                view.showForm = false;
                            }
                        }
                    }
                }
            }
        }
    }

    // Sous-modale ajout peage / pont
    Rectangle {
        anchors.fill: parent
        visible: view.showTollPopup
        color: Qt.rgba(0.02, 0.04, 0.08, 0.92)
        z: 45
        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent
            width: 560; height: 320; radius: 14
            color: theme ? theme.tileStrongColor : "#122138"
            border.color: theme ? theme.warnColor : "#F39C12"; border.width: 2

            Column {
                anchors.fill: parent; anchors.margins: 14; spacing: 10
                Text { text: "Ajouter un péage, pont ou frais"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 17; font.bold: true }

                QuickTagsBar {
                    width: parent.width; theme: view.theme
                    options: ["Péage", "Pont", "Tunnel/Ferry", "Parking"]
                    selectedValue: view.pCat
                    onSelected: { view.pCat = val; }
                }

                QuickTagsBar {
                    width: parent.width; theme: view.theme
                    options: ["Pont de Millau", "Péage Autoroute", "Péage A75", "Viaduc / Tunnel", "Parking"]
                    selectedValue: view.pLabel
                    onSelected: { view.pLabel = val; }
                }

                Row {
                    width: parent.width; spacing: 10
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 54; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: "Montant (" + curr() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: view.pAmount > 0 ? view.pAmount.toFixed(2) : "0.00"; color: theme ? theme.warnColor : "#F39C12"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: "Montant péage / pont", unit: curr(), allowDecimal: true,
                                    value: view.pAmount > 0 ? String(view.pAmount) : "",
                                    onAccept: function(v) { view.pAmount = v; }
                                });
                            }
                        }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 54; radius: 10
                        color: view.pSaveFav ? Qt.rgba(0.18, 0.61, 1.0, 0.22) : Qt.rgba(1, 1, 1, 0.06)
                        border.color: view.pSaveFav ? (theme ? theme.accentColor : "#2E9BFF") : (theme ? theme.borderColor : "#2D476B"); border.width: 1.5
                        Text { anchors.centerIn: parent; text: view.pSaveFav ? "★ Mémoriser en favori" : "Une seule fois"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.pSaveFav = !view.pSaveFav; } }
                    }
                }

                Row {
                    width: parent.width; height: 48; spacing: 12
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.10); border.color: theme ? theme.borderColor : "#2D476B"
                        Text { anchors.centerIn: parent; text: t("cancel", "Annuler"); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 15; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.showTollPopup = false; } }
                    }
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10
                        color: view.pAmount > 0 ? (theme ? theme.warnColor : "#F39C12") : Qt.rgba(1,1,1,0.15)
                        Text { anchors.centerIn: parent; text: "Ajouter"; color: "#08121E"; font.pixelSize: 15; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (view.pAmount <= 0) return;
                                view.addPendingExpense(view.pCat, view.pLabel, view.pAmount);
                                if (view.pSaveFav && dataMgr) {
                                    dataMgr.sendCommand("ADD_TOLL_FAV", [view.pCat, view.pLabel, String(view.pAmount)]);
                                }
                                view.showTollPopup = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
