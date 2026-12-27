import QtQuick 2.6

Rectangle {
    id: pad
    anchors.fill: parent
    color: Qt.rgba(0.03, 0.06, 0.11, 0.92)
    visible: false
    z: 90

    property var theme: null
    property string title: ""
    property string unit: ""
    property string valueText: "0"
    property bool allowDecimal: true
    property string suggestionLabel: ""
    property string suggestionValue: ""
    property var _onAccept: null

    function open(cfgObj) {
        title = cfgObj.title || "";
        unit = cfgObj.unit || "";
        allowDecimal = (cfgObj.allowDecimal !== undefined) ? Boolean(cfgObj.allowDecimal) : true;
        var initVal = (cfgObj.value !== undefined && cfgObj.value !== null) ? String(cfgObj.value) : "";
        valueText = (initVal === "" || initVal === "0") ? "" : initVal;
        suggestionLabel = cfgObj.suggestionLabel || "";
        suggestionValue = (cfgObj.suggestionValue !== undefined) ? String(cfgObj.suggestionValue) : "";
        _onAccept = cfgObj.onAccept || null;
        visible = true;
    }

    function _pressKey(k) {
        if (k === "C") { valueText = ""; return; }
        if (k === "DEL") {
            if (valueText.length > 0) valueText = valueText.substr(0, valueText.length - 1);
            return;
        }
        if (k === ".") {
            if (!allowDecimal) return;
            if (valueText.indexOf(".") !== -1) return;
            valueText = (valueText === "") ? "0." : (valueText + ".");
            return;
        }
        if (valueText === "0") valueText = k;
        else if (valueText.length < 10) valueText = valueText + k;
    }

    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 28, 740)
        height: Math.min(parent.height - 16, 392)
        radius: 16
        color: theme ? theme.tileStrongColor : "#122138"
        border.color: theme ? theme.accentColor : "#2E9BFF"
        border.width: 2

        Row {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 14

            // Colonne gauche : apercu + suggestion + actions
            Item {
                width: 280
                height: parent.height

                Column {
                    anchors.fill: parent
                    spacing: 10

                    Text {
                        width: parent.width
                        text: pad.title
                        color: theme ? theme.textMuted : "#9BB0C9"
                        font.pixelSize: 16
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        width: parent.width
                        height: 82
                        radius: 12
                        color: Qt.rgba(0, 0, 0, 0.35)
                        border.color: theme ? theme.borderColor : "#2D476B"
                        border.width: 1

                        Row {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6

                            Text {
                                width: parent.width - unitTxt.width - 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: pad.valueText === "" ? "0" : pad.valueText
                                color: pad.valueText === "" ? (theme ? theme.textMuted : "#9BB0C9") : (theme ? theme.textPrimary : "#FFFFFF")
                                font.pixelSize: 38
                                font.bold: true
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideLeft
                            }
                            Text {
                                id: unitTxt
                                anchors.verticalCenter: parent.verticalCenter
                                text: pad.unit
                                color: theme ? theme.accentColor : "#2E9BFF"
                                font.pixelSize: 18
                                font.bold: true
                            }
                        }
                    }

                    // Suggestion tactile 1-tap (ex: dernier odometre)
                    Rectangle {
                        width: parent.width
                        height: 46
                        radius: 10
                        visible: pad.suggestionValue !== ""
                        color: Qt.rgba(0.18, 0.61, 1.0, 0.20)
                        border.color: theme ? theme.accentColor : "#2E9BFF"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: pad.suggestionLabel !== "" ? pad.suggestionLabel : pad.suggestionValue
                            color: theme ? theme.textPrimary : "#FFFFFF"
                            font.pixelSize: 14
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { pad.valueText = pad.suggestionValue; }
                        }
                    }

                    Item { width: 1; height: pad.suggestionValue !== "" ? 58 : 114 }

                    Row {
                        width: parent.width
                        height: 58
                        spacing: 10

                        Rectangle {
                            width: (parent.width - 10) / 2
                            height: 58
                            radius: 10
                            color: Qt.rgba(0.90, 0.30, 0.24, 0.25)
                            border.color: theme ? theme.dangerColor : "#E74C3C"
                            border.width: 1.5
                            Text {
                                anchors.centerIn: parent
                                text: "Annuler"
                                color: theme ? theme.textPrimary : "#FFFFFF"
                                font.pixelSize: 16
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { pad.visible = false; }
                            }
                        }

                        Rectangle {
                            width: (parent.width - 10) / 2
                            height: 58
                            radius: 10
                            color: theme ? theme.okColor : "#2ECC71"
                            Text {
                                anchors.centerIn: parent
                                text: "Valider"
                                color: "#09141F"
                                font.pixelSize: 17
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    var outVal = parseFloat(pad.valueText);
                                    if (isNaN(outVal)) outVal = 0;
                                    pad.visible = false;
                                    if (pad._onAccept) pad._onAccept(outVal);
                                }
                            }
                        }
                    }
                }
            }

            // Colonne droite : pave 4x4 geant tactile
            Grid {
                width: parent.width - 294
                height: parent.height
                columns: 4
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: ["7","8","9","DEL","4","5","6","C","1","2","3","+10","0","00",".","+50"]
                    delegate: Rectangle {
                        width: (parent.width - 24) / 4
                        height: (parent.height - 24) / 4
                        radius: 10
                        color: {
                            if (modelData === "DEL") return Qt.rgba(0.95, 0.61, 0.07, 0.25);
                            if (modelData === "C")   return Qt.rgba(0.90, 0.30, 0.24, 0.25);
                            if (modelData === "+10" || modelData === "+50") return Qt.rgba(0.18, 0.61, 1.0, 0.20);
                            return Qt.rgba(1, 1, 1, 0.08);
                        }
                        border.color: (modelData === "." && !pad.allowDecimal) ? Qt.rgba(1,1,1,0.05) : (theme ? theme.borderColor : "#2D476B")
                        border.width: 1
                        opacity: (modelData === "." && !pad.allowDecimal) ? 0.3 : 1.0

                        Text {
                            anchors.centerIn: parent
                            text: modelData === "DEL" ? "⌫" : modelData
                            color: theme ? theme.textPrimary : "#FFFFFF"
                            font.pixelSize: (modelData === "+10" || modelData === "+50") ? 18 : 24
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (modelData === "+10" || modelData === "+50") {
                                    var cur = parseFloat(pad.valueText);
                                    if (isNaN(cur)) cur = 0;
                                    var inc = (modelData === "+10") ? 10 : 50;
                                    pad.valueText = String(Math.round((cur + inc) * 100) / 100);
                                } else {
                                    pad._pressKey(modelData);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
