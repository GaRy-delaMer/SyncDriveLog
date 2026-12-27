import QtQuick 2.6

Rectangle {
    id: dlg
    anchors.fill: parent
    color: Qt.rgba(0.03, 0.06, 0.11, 0.88)
    visible: false
    z: 95

    property var theme: null
    property string title: ""
    property string message: ""
    property bool danger: true
    property var _onYes: null

    function open(t, msg, isDanger, onYesFn) {
        title = t || "";
        message = msg || "";
        danger = Boolean(isDanger);
        _onYes = onYesFn || null;
        visible = true;
    }

    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.centerIn: parent
        width: 480
        height: 220
        radius: 14
        color: theme ? theme.tileStrongColor : "#122138"
        border.color: danger ? (theme ? theme.dangerColor : "#E74C3C") : (theme ? theme.accentColor : "#2E9BFF")
        border.width: 2

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            Text {
                width: parent.width
                text: dlg.title
                color: theme ? theme.textPrimary : "#FFFFFF"
                font.pixelSize: 19
                font.bold: true
            }
            Text {
                width: parent.width
                height: 76
                text: dlg.message
                color: theme ? theme.textMuted : "#9BB0C9"
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            Row {
                width: parent.width
                height: 50
                spacing: 14

                Rectangle {
                    width: (parent.width - 14) / 2
                    height: 50
                    radius: 10
                    color: Qt.rgba(1, 1, 1, 0.10)
                    border.color: theme ? theme.borderColor : "#2D476B"
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Annuler"
                        color: theme ? theme.textPrimary : "#FFFFFF"
                        font.pixelSize: 15
                        font.bold: true
                    }
                    MouseArea { anchors.fill: parent; onClicked: { dlg.visible = false; } }
                }

                Rectangle {
                    width: (parent.width - 14) / 2
                    height: 50
                    radius: 10
                    color: dlg.danger ? (theme ? theme.dangerColor : "#E74C3C") : (theme ? theme.okColor : "#2ECC71")
                    Text {
                        anchors.centerIn: parent
                        text: "Confirmer"
                        color: "#FFFFFF"
                        font.pixelSize: 15
                        font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            dlg.visible = false;
                            if (dlg._onYes) dlg._onYes();
                        }
                    }
                }
            }
        }
    }
}
