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

    property int subTab: 0 // 0 = USB/Export, 1 = Apparence, 2 = Vehicule, 3 = A propos
    property string aboutText: ""

    function t(k, fb) { return (i18n && i18n.t(k) !== k) ? i18n.t(k) : fb; }

    function loadReadme() {
        if (!cfg || !i18n) return;
        var fn = "README.md";
        if (i18n.activeLang === "fr") fn = "README_FR.md";
        else if (i18n.activeLang === "de") fn = "README_DE.md";
        var xhr = new XMLHttpRequest();
        xhr.open("GET", cfg.docsDir + "/" + fn + "?_t=" + new Date().getTime(), true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if ((xhr.status === 200 || xhr.status === 0) && xhr.responseText) {
                    aboutText = xhr.responseText;
                } else {
                    aboutText = "SyncDriveLog v" + cfg.modVersion + " - GaRy delaMer";
                }
            }
        };
        xhr.send();
    }

    function firstUsbMount() {
        if (dataMgr && dataMgr.usbData && dataMgr.usbData.drives && dataMgr.usbData.drives.length > 0) {
            return dataMgr.usbData.drives[0].path;
        }
        return "";
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Sous-onglets pilules
        Row {
            width: parent.width; height: 42; spacing: 8
            Repeater {
                model: ["USB / Export", "Apparence", "Véhicule", "À propos"]
                delegate: Rectangle {
                    width: (parent.width - 24) / 4; height: 42; radius: 10
                    color: view.subTab === index ? (theme ? theme.accentColor : "#2E9BFF") : (theme ? theme.tileColor : "#122138")
                    border.color: theme ? theme.borderColor : "#2D476B"; border.width: 1
                    Text { anchors.centerIn: parent; text: modelData; color: view.subTab === index ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 13; font.bold: true }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            view.subTab = index;
                            if (index === 3) view.loadReadme();
                        }
                    }
                }
            }
        }

        // 0. USB / Export / Backup / Restore
        Column {
            visible: view.subTab === 0
            width: parent.width; height: parent.height - 50; spacing: 8

            Rectangle {
                width: parent.width; height: 46; radius: 10
                color: theme ? theme.tileColor : "#122138"; border.color: view.firstUsbMount() !== "" ? (theme ? theme.okColor : "#2ECC71") : (theme ? theme.borderColor : "#2D476B"); border.width: 1.5
                Row {
                    anchors.fill: parent; anchors.margins: 10; spacing: 10
                    Image { width: 24; height: 24; source: "../assets/usb.png"; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            var drives = (dataMgr && dataMgr.usbData && dataMgr.usbData.drives) ? dataMgr.usbData.drives : [];
                            if (drives.length === 0) return "Clé USB : Absente (insérer usb0..usb3)";
                            return "Clé USB : " + drives[0].name.toUpperCase() + " (" + drives[0].path + ")  •  " + drives[0].free_mb + " MB libres";
                        }
                        color: view.firstUsbMount() !== "" ? (theme ? theme.okColor : "#2ECC71") : (theme ? theme.warnColor : "#F39C12")
                        font.pixelSize: 13; font.bold: true
                    }
                }
            }

            Row {
                width: parent.width; height: 54; spacing: 10
                Rectangle {
                    width: (parent.width - 10) / 2; height: 54; radius: 10
                    color: view.firstUsbMount() !== "" ? (theme ? theme.accentColor : "#2E9BFF") : Qt.rgba(1,1,1,0.10)
                    Text { anchors.centerIn: parent; text: "Exporter CSV (Excel)"; color: view.firstUsbMount() !== "" ? "#08121E" : (theme ? theme.textMuted : "#9BB0C9"); font.pixelSize: 14; font.bold: true }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            var m = view.firstUsbMount();
                            if (m !== "" && dataMgr) dataMgr.sendCommand("EXPORT_CSV", [m]);
                        }
                    }
                }
                Rectangle {
                    width: (parent.width - 10) / 2; height: 54; radius: 10
                    color: view.firstUsbMount() !== "" ? (theme ? theme.okColor : "#2ECC71") : Qt.rgba(1,1,1,0.10)
                    Text { anchors.centerIn: parent; text: "Sauvegarder BDD (.sqlite)"; color: view.firstUsbMount() !== "" ? "#08121E" : (theme ? theme.textMuted : "#9BB0C9"); font.pixelSize: 14; font.bold: true }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            var m = view.firstUsbMount();
                            if (m !== "" && dataMgr) dataMgr.sendCommand("BACKUP_DB", [m]);
                        }
                    }
                }
            }

            // Statut derniere operation
            Text {
                width: parent.width
                text: "Statut démon : " + ((dataMgr && dataMgr.statusData.last_msg) ? dataMgr.statusData.last_msg : "ready")
                color: (dataMgr && dataMgr.statusData.last_ok === false) ? (theme ? theme.dangerColor : "#E74C3C") : (theme ? theme.textMuted : "#9BB0C9")
                font.pixelSize: 12; elide: Text.ElideRight
            }

            // Liste sauvegardes .sqlite trouvees sur USB + images fond
            Rectangle {
                width: parent.width; height: parent.height - 140; radius: 10
                color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Column {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    Text { text: "Sauvegardes .sqlite / Images détectées sur USB :"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true }

                    ListView {
                        width: parent.width; height: parent.height - 26; clip: true; spacing: 6
                        model: {
                            var list = [];
                            var bks = (dataMgr && dataMgr.usbData && dataMgr.usbData.backups) ? dataMgr.usbData.backups : [];
                            var imgs = (dataMgr && dataMgr.usbData && dataMgr.usbData.images) ? dataMgr.usbData.images : [];
                            for (var i = 0; i < bks.length; i++) list.push({ kind: "db", label: "Restaurer : " + bks[i].label, path: bks[i].path });
                            for (var j = 0; j < imgs.length; j++) list.push({ kind: "img", label: "Fond USB : " + imgs[j].label, path: imgs[j].path });
                            return list;
                        }
                        delegate: Rectangle {
                            width: ListView.view.width; height: 40; radius: 8
                            color: Qt.rgba(1, 1, 1, 0.08); border.color: theme ? theme.borderColor : "#2D476B"
                            Text { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 10; text: modelData.label; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 12 }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (modelData.kind === "db") {
                                        confirmDlg.open("Restaurer BDD", "Remplacer la base actuelle par " + modelData.label + " ?", true, function() {
                                            dataMgr.sendCommand("RESTORE_DB", [modelData.path]);
                                        });
                                    } else {
                                        dataMgr.sendCommand("IMPORT_BG", [modelData.path]);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 1. Apparence (Themes, Pastilles Accent, Opacite tuiles, Fond)
        Column {
            visible: view.subTab === 1
            width: parent.width; height: parent.height - 50; spacing: 10

            Rectangle {
                width: parent.width; height: 74; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Column {
                    anchors.fill: parent; anchors.margins: 8; spacing: 6
                    Text { text: "Thème"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12 }
                    Row {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [
                                { id: "ford_night", label: "Ford Night" },
                                { id: "sport_st",   label: "Sport ST"   },
                                { id: "amber_gt",   label: "Ambre GT"   },
                                { id: "day_light",  label: "Jour Clair" }
                            ]
                            delegate: Rectangle {
                                width: (parent.width - 24) / 4; height: 34; radius: 8
                                color: (theme && theme.themeId === modelData.id) ? theme.accentColor : Qt.rgba(1, 1, 1, 0.08)
                                Text { anchors.centerIn: parent; text: modelData.label; color: (theme && theme.themeId === modelData.id) ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 12; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (theme) theme.themeId = modelData.id;
                                        if (dataMgr) dataMgr.sendCommand("SET_SETTING", ["theme_id", modelData.id]);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Pastilles couleur d'accent (style SyncMood)
            Rectangle {
                width: parent.width; height: 60; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Row {
                    anchors.fill: parent; anchors.margins: 12; spacing: 14
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "Couleur d'accent"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 14; font.bold: true; width: 170 }
                    Repeater {
                        model: theme ? theme.accentPalette : []
                        delegate: Rectangle {
                            width: 34; height: 34; radius: 17; anchors.verticalCenter: parent.verticalCenter
                            color: modelData
                            border.color: (theme && theme.accentHex === modelData) ? "#FFFFFF" : "transparent"
                            border.width: 3
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (theme) theme.accentHex = modelData;
                                    if (dataMgr) dataMgr.sendCommand("SET_SETTING", ["accent_color", modelData]);
                                }
                            }
                        }
                    }
                }
            }

            // Opacite des tuiles
            Rectangle {
                width: parent.width; height: 68; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Column {
                    anchors.fill: parent; anchors.margins: 8; spacing: 6
                    Text { text: "Transparence des tuiles"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12 }
                    Row {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [0, 25, 50, 75, 95]
                            delegate: Rectangle {
                                width: (parent.width - 32) / 5; height: 32; radius: 8
                                color: (theme && theme.tileOpacityPct === modelData) ? theme.accentColor : Qt.rgba(1, 1, 1, 0.08)
                                Text { anchors.centerIn: parent; text: modelData + "%"; color: (theme && theme.tileOpacityPct === modelData) ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 12; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (theme) theme.tileOpacityPct = modelData;
                                        if (dataMgr) dataMgr.sendCommand("SET_SETTING", ["tile_opacity", String(modelData)]);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Arriere-plan
            Rectangle {
                width: parent.width; height: 68; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Column {
                    anchors.fill: parent; anchors.margins: 8; spacing: 6
                    Text { text: "Arrière-plan"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 12 }
                    Row {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [
                                { id: "transparent", label: "Transparent (SYNC)" },
                                { id: "theme",       label: "Dégradé thème" },
                                { id: "custom_usb",  label: "Photo USB importée" }
                            ]
                            delegate: Rectangle {
                                width: (parent.width - 16) / 3; height: 32; radius: 8
                                color: (theme && theme.bgMode === modelData.id) ? theme.accentColor : Qt.rgba(1, 1, 1, 0.08)
                                Text { anchors.centerIn: parent; text: modelData.label; color: (theme && theme.bgMode === modelData.id) ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 12; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (theme) theme.bgMode = modelData.id;
                                        if (dataMgr) dataMgr.sendCommand("SET_SETTING", ["bg_mode", modelData.id]);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 2. Vehicule & Reglages
        Column {
            visible: view.subTab === 2
            width: parent.width; height: parent.height - 50; spacing: 10

            Row {
                width: parent.width; spacing: 10
                Rectangle {
                    width: (parent.width - 10) / 2; height: 58; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                    Column {
                        anchors.fill: parent; anchors.margins: 8
                        Text { text: "Odomètre de référence"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                        Text { text: String(Math.round(Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0))) + " km"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 18; font.bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            numPad.open({
                                title: "Odomètre actuel", unit: "km", allowDecimal: false,
                                value: String(Math.round(Number((dataMgr && dataMgr.dashboardData.odometer_km) || 0))),
                                onAccept: function(v) { dataMgr.sendCommand("SET_SETTING", ["last_odometer_km", String(v)]); }
                            });
                        }
                    }
                }

                Rectangle {
                    width: (parent.width - 10) / 2; height: 58; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                    Column {
                        anchors.fill: parent; anchors.margins: 8
                        Text { text: "Capacité réservoir (L)"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                        Text { text: ((dataMgr && dataMgr.settingsData.tank_capacity_l) || "52") + " L"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 18; font.bold: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            numPad.open({
                                title: "Capacité réservoir", unit: "L", allowDecimal: false,
                                value: (dataMgr && dataMgr.settingsData.tank_capacity_l) || "52",
                                onAccept: function(v) { dataMgr.sendCommand("SET_SETTING", ["tank_capacity_l", String(Math.round(v))]); }
                            });
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width; height: 68; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Column {
                    anchors.fill: parent; anchors.margins: 8; spacing: 6
                    Text { text: "Carburant par défaut"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                    QuickTagsBar {
                        width: parent.width; theme: view.theme
                        options: ["SP95-E10", "SP98", "SP95", "E85", "Diesel"]
                        selectedValue: (dataMgr && dataMgr.settingsData.default_fuel_grade) || "SP95-E10"
                        onSelected: { dataMgr.sendCommand("SET_SETTING", ["default_fuel_grade", val]); }
                    }
                }
            }

            Row {
                width: parent.width; spacing: 10
                Rectangle {
                    width: (parent.width - 10) / 2; height: 64; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                    Column {
                        anchors.fill: parent; anchors.margins: 8; spacing: 4
                        Text { text: "Devise"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                        QuickTagsBar {
                            width: parent.width; theme: view.theme
                            options: ["€", "$", "£", "CHF"]
                            selectedValue: (dataMgr && dataMgr.settingsData.currency) || "€"
                            onSelected: { dataMgr.sendCommand("SET_SETTING", ["currency", val]); }
                        }
                    }
                }
                Rectangle {
                    width: (parent.width - 10) / 2; height: 64; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                    Column {
                        anchors.fill: parent; anchors.margins: 8; spacing: 4
                        Text { text: "Séparateur CSV Excel"; color: theme ? theme.textMuted : "#9BB0C9"; font.pixelSize: 11 }
                        QuickTagsBar {
                            width: parent.width; theme: view.theme
                            options: [";", ","]
                            selectedValue: (dataMgr && dataMgr.settingsData.csv_separator) || ";"
                            onSelected: { dataMgr.sendCommand("SET_SETTING", ["csv_separator", val]); }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width; height: 46; radius: 10
                color: Qt.rgba(0.90, 0.30, 0.24, 0.22); border.color: theme ? theme.dangerColor : "#E74C3C"; border.width: 1.5
                Text { anchors.centerIn: parent; text: "Réinitialiser la base SQLite"; color: theme ? theme.dangerColor : "#E74C3C"; font.pixelSize: 14; font.bold: true }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        confirmDlg.open("Réinitialiser BDD", "Effacer tous les pleins, trajets et entretiens ? (Une copie de secours reste sur le disque)", true, function() {
                            dataMgr.sendCommand("RESET_DB", []);
                        });
                    }
                }
            }
        }

        // 3. Langue & A propos (README*.md)
        Column {
            visible: view.subTab === 3
            width: parent.width; height: parent.height - 50; spacing: 8

            Rectangle {
                width: parent.width; height: 50; radius: 10; color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Row {
                    anchors.fill: parent; anchors.margins: 8; spacing: 8
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "Langue :"; color: theme ? theme.textPrimary : "#FFFFFF"; font.pixelSize: 13; font.bold: true; width: 76 }
                    Repeater {
                        model: [
                            { id: "auto", lbl: "Auto" },
                            { id: "fr",   lbl: "FR"   },
                            { id: "en",   lbl: "EN"   },
                            { id: "de",   lbl: "DE"   }
                        ]
                        delegate: Rectangle {
                            width: 72; height: 32; radius: 8; anchors.verticalCenter: parent.verticalCenter
                            color: (i18n && i18n.selectedLang === modelData.id) ? (theme ? theme.accentColor : "#2E9BFF") : Qt.rgba(1,1,1,0.08)
                            Text { anchors.centerIn: parent; text: modelData.lbl; color: (i18n && i18n.selectedLang === modelData.id) ? "#08121E" : (theme ? theme.textPrimary : "#FFFFFF"); font.pixelSize: 12; font.bold: true }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (dataMgr) dataMgr.sendCommand("SET_SETTING", ["language", modelData.id]);
                                    if (i18n) { i18n.selectedLang = modelData.id; i18n.reload(); }
                                    view.loadReadme();
                                }
                            }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "SQLite " + ((dataMgr && dataMgr.statusData.sqlite_version) || "3.24.0")
                        color: theme ? theme.okColor : "#2ECC71"; font.pixelSize: 11; font.bold: true
                    }
                }
            }

            Rectangle {
                width: parent.width; height: parent.height - 58; radius: 10
                color: theme ? theme.tileColor : "#122138"; border.color: theme ? theme.borderColor : "#2D476B"
                Flickable {
                    anchors.fill: parent; anchors.margins: 10
                    contentHeight: readmeTxt.implicitHeight
                    clip: true
                    Text {
                        id: readmeTxt
                        width: parent.width
                        text: view.aboutText
                        color: theme ? theme.textPrimary : "#FFFFFF"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
