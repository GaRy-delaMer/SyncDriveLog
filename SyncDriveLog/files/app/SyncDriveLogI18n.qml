import QtQuick 2.6

QtObject {
    id: i18n

    property string langsDir: ""
    property string selectedLang: "auto"
    property string systemLocale: "fr_FR"
    property string activeLang: "fr"
    property var dict: ({})

    readonly property var fallbackFr: ({
        "nav_board": "Bord",
        "nav_fuel": "Carburant",
        "nav_trips": "Trajets",
        "nav_maint": "Entretiens",
        "nav_tools": "Outils",
        "odometer": "Odomètre",
        "avg_conso": "Conso moy.",
        "cost_per_100": "Coût / 100",
        "month_trips": "Trajets mois",
        "maintenance": "Entretiens",
        "add_fuel": "+ Plein",
        "add_trip": "+ Trajet",
        "add_maint": "+ Entretien",
        "save": "Valider",
        "cancel": "Annuler",
        "clear": "Effacer",
        "delete": "Supprimer",
        "confirm": "Confirmer"
    })

    function resolveLangCode(sel, sysLoc) {
        if (sel === "fr" || sel === "en" || sel === "de") return sel;
        var l = (sysLoc || "").toLowerCase();
        if (l.indexOf("fr") === 0) return "fr";
        if (l.indexOf("de") === 0) return "de";
        return "en";
    }

    function reload() {
        var code = resolveLangCode(selectedLang, systemLocale);
        activeLang = code;
        if (!langsDir) return;
        var xhr = new XMLHttpRequest();
        xhr.open("GET", langsDir + "/" + code + ".json?_t=" + new Date().getTime(), true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if (xhr.status === 200 || xhr.status === 0) {
                    try {
                        var parsed = JSON.parse(xhr.responseText);
                        if (parsed) dict = parsed;
                    } catch (e) {}
                }
            }
        };
        xhr.send();
    }

    function t(key) {
        if (dict && dict[key] !== undefined) return dict[key];
        if (fallbackFr[key] !== undefined) return fallbackFr[key];
        return key;
    }
}
