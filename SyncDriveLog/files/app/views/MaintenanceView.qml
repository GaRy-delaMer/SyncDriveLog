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

    property int subTab: 0 // 0 = A prevoir, 1 = Historique
    property bool showHistForm: false
    property bool showRuleForm: false

    // Champs intervention
    property int hRuleId: 0
    property string hTitle: "Vidange & filtre huile"
    property string hCat: "Entretien"
    property real hOdo: 0
    property real hCost: 0
    property string hProvider: "Garage"

    // Champs edition regle
    property int rId: 0
    property string rTitle: ""
    property int rIntKm: 15000
    property int rIntMo: 12
    property int rWarnKm: 1000
    property int rWarnMo: 30
    property real rLastOdo: 0
    property string rLastDate: ""
    property bool rEnabled: true

    function t(k, fb) { return (i18n && i18n.t(k) !== k) ? i18n.t(k) : fb; }
    function curr() { return (dataMgr && dataMgr.settingsData.currency) ? dataMgr.settingsData.currency : "€"; }
    function udist() { return (dataMgr && dataMgr.settingsData.unit_distance) ? dataMgr.settingsData.unit_distance : "km"; }

    function openDoneModal(ruleObj) {
        if (ruleObj) {
            hRuleId = Number(ruleObj.id || 0);
            hTitle = ruleObj.title || "";
        } else {
            hRuleId = 0;
            hTitle = "Vidange & filtre huile";
        }
        hCat = "Entretien";
        hOdo = Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0);
        hCost = 0;
        hProvider = "Garage";
        showHistForm = true;
    }

    function openRuleEdit(ruleObj) {
        rId = Number(ruleObj.id || 0);
        rTitle = ruleObj.title || "";
        rIntKm = Number(ruleObj.interval_km || 0);
        rIntMo = Number(ruleObj.interval_months || 0);
        rWarnKm = Number(ruleObj.warn_km || 1000);
        rWarnMo = Number(ruleObj.warn_days || 30);
        rLastOdo = Number(ruleObj.last_odo_km || 0);
        rLastDate = ruleObj.last_date_iso || "";
        rEnabled = Number(ruleObj.enabled) === 1;
        showRuleForm = true;
    }

    function statusColor(st) {
        if (st === "OVERDUE") return theme ? theme.dangerColor : "#E74C3C";
        if (st === "WARNING") return theme ? theme.warnColor : "#F39C12";
        if (st === "OK")      return theme ? theme.okColor : "#2ECC71";
        return theme ? theme.textMuted : "#9BB0C9";
    }

    function progressRatio(rule) {
        if (rule.status === "UNSET" || rule.status === "DISABLED") return 0.0;
        var ratio = 0.0;
        if (rule.interval_km > 0 && rule.last_odo_km > 0) {
            var rk = 1.0 - (Number(rule.remaining_km) / Number(rule.interval_km));
            if (rk > ratio) ratio = rk;
        }
        if (rule.interval_months > 0 && rule.last_date_iso !== "") {
            var totDays = Number(rule.interval_months) * 30.4;
            var rd = 1.0 - (Number(rule.remaining_days) / totDays);
            if (rd > ratio) ratio = rd;
        }
        return Math.max(0.0, Math.min(1.0, ratio));
    }

    Component.onCompleted: {
        if (appRoot && appRoot.quickAddMaintRequested) {
            appRoot.quickAddMaintRequested = false;
            openDoneModal(null);
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Barre sous-onglets + bouton + Intervention
        Row {
            width: parent.width; height: 46; spacing: 8

            Rectangle {
                width: 170; height: 46; radius: 10
                color: view.subTab === 0 ? (theme ? theme.accentColor : "#2E9BFF") : (theme ? theme.tileColor : "#122138")
                border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                Text { anchors.centerIn: parent; text: t("maint_upcoming", "À prévoir"); color: view.subTab === 0 ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 14; font.bold: true }
                MouseArea { anchors.fill: parent; onClicked: { view.subTab = 0; } }
            }

            Rectangle {
                width: 170; height: 46; radius: 10
                color: view.subTab === 1 ? (theme ? theme.accentColor : "#2E9BFF") : (theme ? theme.tileColor : "#122138")
                border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                Text { anchors.centerIn: parent; text: t("maint_history", "Historique"); color: view.subTab === 1 ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 14; font.bold: true }
                MouseArea { anchors.fill: parent; onClicked: { view.subTab = 1; } }
            }

            Item { width: parent.width - 340 - 154 - 24; height: 1 }

            Rectangle {
                width: 154; height: 46; radius: 10
                color: theme ? theme.warnColor : "#F39C12"
                Text { anchors.centerIn: parent; text: t("add_maint", "+ Intervention"); color: "#08121E"; font.pixelSize: 14; font.bold: true }
                MouseArea { anchors.fill: parent; onClicked: { view.openDoneModal(null); } }
            }
        }

        // Sous-vue 0 : Echeances a prevoir
        ListView {
            visible: view.subTab === 0
            width: parent.width
            height: parent.height - 54
            clip: true
            spacing: 6
            model: (dataMgr && dataMgr.maintData && dataMgr.maintData.rules) ? dataMgr.maintData.rules : []

            delegate: Rectangle {
                width: ListView.view.width
                height: 70
                radius: 10
                color: theme ? theme.tileColor : "#122138"
                border.color: (modelData.status === "OVERDUE" || modelData.status === "WARNING") ? view.statusColor(modelData.status) : (theme ? theme.borderColor : "#2D476B")
                border.width: (modelData.status === "OVERDUE" || modelData.status === "WARNING") ? 1.5 : 1
                opacity: Number(modelData.enabled) === 1 ? 1.0 : 0.45

                Row {
                    anchors.fill: parent; anchors.margins: 10; spacing: 8

                    Column {
                        width: parent.width - btnEditRule.width - btnDoneRule.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Row {
                            width: parent.width; spacing: 8
                            Rectangle { width: 10; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: view.statusColor(modelData.status) }
                            Text {
                                width: parent.width - 18
                                text: modelData.title
                                color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 14; font.bold: true; elide: Text.ElideRight
                            }
                        }

                        // Barre de progression
                        Rectangle {
                            width: parent.width; height: 6; radius: 3
                            color: Qt.rgba(1, 1, 1, 0.12)
                            Rectangle {
                                height: parent.height; radius: 3
                                width: parent.width * view.progressRatio(modelData)
                                color: view.statusColor(modelData.status)
                            }
                        }

                        Text {
                            width: parent.width
                            text: {
                                if (modelData.status === "DISABLED") return "Désactivé";
                                if (modelData.status === "UNSET") {
                                    var iv = [];
                                    if (modelData.interval_km > 0) iv.push(modelData.interval_km + " " + udist());
                                    if (modelData.interval_months > 0) iv.push(modelData.interval_months + " mois");
                                    return "Non calibré (" + iv.join(" / ") + ") — Appuyer sur Fait !";
                                }
                                var p = [];
                                if (modelData.remaining_km < 999990) p.push((modelData.remaining_km <= 0 ? "Dépassé de " + Math.abs(modelData.remaining_km) : "Reste " + modelData.remaining_km) + " " + udist());
                                if (modelData.remaining_days < 999990) p.push((modelData.remaining_days <= 0 ? "Retard " + Math.abs(modelData.remaining_days) : modelData.remaining_days) + " j");
                                return p.join("  •  ");
                            }
                            color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11; elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        id: btnEditRule
                        width: 72; height: 38; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.08); border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                        Text { anchors.centerIn: parent; text: "Régler"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 12; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.openRuleEdit(modelData); } }
                    }

                    Rectangle {
                        id: btnDoneRule
                        width: 78; height: 38; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: theme ? theme.okColor : "#2ECC71"
                        Text { anchors.centerIn: parent; text: "✓ Fait !"; color: "#08121E"; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.openDoneModal(modelData); } }
                    }
                }
            }
        }

        // Sous-vue 1 : Historique interventions
        Column {
            visible: view.subTab === 1
            width: parent.width
            height: parent.height - 54
            spacing: 6

            Rectangle {
                width: parent.width; height: 38; radius: 8
                color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: "Coût entretiens année : " + Number((dataMgr && dataMgr.maintData.stats.year_cost) || 0).toFixed(2) + " " + curr() +
                          "   •   Total : " + Number((dataMgr && dataMgr.maintData.stats.total_cost) || 0).toFixed(2) + " " + curr()
                    color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true
                }
            }

            ListView {
                width: parent.width
                height: parent.height - 44
                clip: true
                spacing: 6
                model: (dataMgr && dataMgr.maintData && dataMgr.maintData.history) ? dataMgr.maintData.history : []

                delegate: Rectangle {
                    width: ListView.view.width; height: 58; radius: 10
                    color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                    Row {
                        anchors.fill: parent; anchors.margins: 10; spacing: 8
                        Column {
                            width: parent.width - costH.width - delH.width - 16
                            anchors.verticalCenter: parent.verticalCenter
                            Text { text: modelData.date_iso + "  •  " + Math.round(modelData.odometer_km) + " " + udist() + "  •  " + modelData.title; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; width: parent.width }
                            Text { text: modelData.category + "  •  " + modelData.provider; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11; elide: Text.ElideRight; width: parent.width }
                        }
                        Text { id: costH; width: 84; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Number(modelData.cost).toFixed(2) + " " + curr(); color: theme ? theme.warnColor : "#F39C12"; font.pixelSize: 14; font.bold: true }
                        Rectangle {
                            id: delH; width: 34; height: 34; radius: 8; anchors.verticalCenter: parent.verticalCenter
                            color: Qt.rgba(0.90, 0.30, 0.24, 0.22)
                            Text { anchors.centerIn: parent; text: "×"; color: theme ? theme.dangerColor : "#E74C3C"; font.pixelSize: 20; font.bold: true }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    confirmDlg.open(t("delete", "Supprimer"), "Supprimer cette intervention ?", true, function() {
                                        dataMgr.sendCommand("DEL_MAINT_HIST", [String(modelData.id)]);
                                    });
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Modale Ajout intervention / Marquer Fait
    Rectangle {
        anchors.fill: parent; visible: view.showHistForm; color: Qt.rgba(0.03, 0.06, 0.11, 0.90); z: 30
        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent; width: parent.width - 20; height: parent.height - 16; radius: 14
            color: theme ? theme.tileStrongColor : "#122138"; border.color: theme ? theme.warnColor : "#F39C12"; border.width: 1.5

            Column {
                anchors.fill: parent; anchors.margins: 12; spacing: 10
                Text { text: view.hRuleId > 0 ? ("Valider : " + view.hTitle) : "Nouvelle intervention"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 17; font.bold: true }

                QuickTagsBar {
                    visible: view.hRuleId === 0
                    width: parent.width; theme: view.theme
                    options: ["Vidange & filtre", "Pneus", "Freins", "Filtres", "Batterie", "Contrôle technique", "Réparation"]
                    selectedValue: view.hTitle
                    onSelected: { view.hTitle = val; }
                }

                Row {
                    width: parent.width; spacing: 10
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 56; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: "Odomètre (" + udist() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: String(Math.round(view.hOdo)); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: "Odomètre intervention", unit: udist(), allowDecimal: false,
                                    value: view.hOdo > 0 ? String(Math.round(view.hOdo)) : "",
                                    onAccept: function(v) { view.hOdo = v; }
                                });
                            }
                        }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 56; radius: 10
                        color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: "Coût (" + curr() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: view.hCost.toFixed(2); color: theme ? theme.warnColor : "#F39C12"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                numPad.open({
                                    title: "Coût intervention", unit: curr(), allowDecimal: true,
                                    value: view.hCost > 0 ? String(view.hCost) : "",
                                    onAccept: function(v) { view.hCost = v; }
                                });
                            }
                        }
                    }
                }

                QuickTagsBar {
                    width: parent.width; theme: view.theme
                    options: ["Entretien", "Pneus", "Réparation", "Contrôle", "Accessoire"]
                    selectedValue: view.hCat
                    onSelected: { view.hCat = val; }
                }

                QuickTagsBar {
                    width: parent.width; theme: view.theme
                    options: ["Ford", "Garage", "Centre Auto", "Fait soi-même"]
                    selectedValue: view.hProvider
                    onSelected: { view.hProvider = val; }
                }

                Row {
                    width: parent.width; height: 48; spacing: 12
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10; color: Qt.rgba(1, 1, 1, 0.10); border.color: theme ? theme.borderColor : "#2D476B"
                        Text { anchors.centerIn: parent; text: t("cancel", "Annuler"); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 15; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.showHistForm = false; } }
                    }
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10; color: theme ? theme.okColor : "#2ECC71"
                        Text { anchors.centerIn: parent; text: t("save", "Enregistrer"); color: "#08121E"; font.pixelSize: 15; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (!dataMgr) return;
                                dataMgr.sendCommand("ADD_MAINT_HIST", [
                                    String(view.hRuleId), view.hTitle, view.hCat, "",
                                    String(view.hOdo), String(view.hCost), view.hProvider, ""
                                ]);
                                view.showHistForm = false;
                            }
                        }
                    }
                }
            }
        }
    }

    // Modale Reglage regle d'entretien
    Rectangle {
        anchors.fill: parent; visible: view.showRuleForm; color: Qt.rgba(0.03, 0.06, 0.11, 0.90); z: 35
        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent; width: parent.width - 30; height: 310; radius: 14
            color: theme ? theme.tileStrongColor : "#122138"; border.color: theme ? theme.accentColor : "#2E9BFF"; border.width: 1.5

            Column {
                anchors.fill: parent; anchors.margins: 14; spacing: 10
                Text { text: "Régler : " + view.rTitle; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 17; font.bold: true }

                Grid {
                    width: parent.width; columns: 2; rowSpacing: 10; columnSpacing: 10

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 56; radius: 10; color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: "Intervalle (" + udist() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: String(view.rIntKm); color: theme ? theme.accentColor : "#2E9BFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea { anchors.fill: parent; onClicked: { numPad.open({ title: "Intervalle km (0 = désactivé)", unit: udist(), allowDecimal: false, value: String(view.rIntKm), onAccept: function(v) { view.rIntKm = Math.round(v); } }); } }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 56; radius: 10; color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: "Intervalle (mois)"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: String(view.rIntMo) + " mois"; color: theme ? theme.accentColor : "#2E9BFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea { anchors.fill: parent; onClicked: { numPad.open({ title: "Intervalle mois (0 = désactivé)", unit: "mois", allowDecimal: false, value: String(view.rIntMo), onAccept: function(v) { view.rIntMo = Math.round(v); } }); } }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 56; radius: 10; color: Qt.rgba(1, 1, 1, 0.07); border.color: theme ? theme.borderColor : "#2D476B"
                        Column {
                            anchors.fill: parent; anchors.margins: 8
                            Text { text: "Dernier fait à (" + udist() + ")"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                            Text { text: String(Math.round(view.rLastOdo)); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 20; font.bold: true }
                        }
                        MouseArea { anchors.fill: parent; onClicked: { numPad.open({ title: "Dernier kilométrage", unit: udist(), allowDecimal: false, value: String(Math.round(view.rLastOdo)), onAccept: function(v) { view.rLastOdo = v; } }); } }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2; height: 56; radius: 10
                        color: view.rEnabled ? Qt.rgba(0.18, 0.80, 0.44, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                        border.color: view.rEnabled ? (theme ? theme.okColor : "#2ECC71") : (theme ? theme.borderColor : "#2D476B"); border.width: 1.5
                        Text { anchors.centerIn: parent; text: view.rEnabled ? "✓ Suivi activé" : "Suivi désactivé"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 14; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.rEnabled = !view.rEnabled; } }
                    }
                }

                Row {
                    width: parent.width; height: 48; spacing: 12
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10; color: Qt.rgba(1, 1, 1, 0.10); border.color: theme ? theme.borderColor : "#2D476B"
                        Text { anchors.centerIn: parent; text: t("cancel", "Annuler"); color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 15; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { view.showRuleForm = false; } }
                    }
                    Rectangle {
                        width: (parent.width - 12) / 2; height: 48; radius: 10; color: theme ? theme.okColor : "#2ECC71"
                        Text { anchors.centerIn: parent; text: t("save", "Enregistrer"); color: "#08121E"; font.pixelSize: 15; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (!dataMgr) return;
                                dataMgr.sendCommand("UPD_MAINT_RULE", [
                                    String(view.rId), view.rTitle, String(view.rIntKm), String(view.rIntMo),
                                    String(view.rWarnKm), String(view.rWarnMo), String(view.rLastOdo),
                                    view.rLastDate, view.rEnabled ? "1" : "0"
                                ]);
                                view.showRuleForm = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
