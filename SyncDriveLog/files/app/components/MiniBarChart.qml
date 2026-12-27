import QtQuick 2.6

Item {
    id: chart
    property var theme: null
    property var values: []     // [{ label: "18/04", value: 7.0 }, ...]
    property real avgValue: 0
    property string unit: ""
    property color barColor: theme ? theme.accentColor : "#2E9BFF"

    readonly property real maxVal: {
        var m = avgValue > 0 ? avgValue * 1.25 : 10;
        for (var i = 0; i < values.length; i++) {
            var v = Number(values[i].value || 0);
            if (v * 1.15 > m) m = v * 1.15;
        }
        return m > 0 ? m : 1;
    }

    // Ligne moyenne horizontale
    Rectangle {
        visible: chart.avgValue > 0 && chart.values.length > 0
        x: 4
        width: parent.width - 8
        height: 1
        y: Math.max(10, (parent.height - 22) * (1.0 - (chart.avgValue / chart.maxVal)))
        color: chart.theme ? chart.theme.warnColor : "#F39C12"
        opacity: 0.75
        z: 5
    }

    Row {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 6

        Repeater {
            model: chart.values
            delegate: Item {
                width: chart.values.length > 0 ? Math.max(14, (parent.width - ((chart.values.length - 1) * 6)) / chart.values.length) : 20
                height: parent.height

                property real val: Number(modelData.value || 0)
                property real barH: Math.max(4, (parent.height - 34) * (val / chart.maxVal))

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(0, parent.height - 18 - barRect.height - 15)
                    text: val > 0 ? val.toFixed(1) : ""
                    color: chart.theme ? chart.theme.textPrimary : "#FFFFFF"
                    font.pixelSize: 10
                    font.bold: true
                }

                Rectangle {
                    id: barRect
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: lblTxt.top
                    anchors.bottomMargin: 3
                    width: Math.min(28, parent.width - 2)
                    height: barH
                    radius: 4
                    color: chart.barColor
                }

                Text {
                    id: lblTxt
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    text: modelData.label || ""
                    color: chart.theme ? chart.theme.textMuted : "#9BB0C9"
                    font.pixelSize: 10
                }
            }
        }
    }
}
