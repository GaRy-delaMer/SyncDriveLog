
import QtQuick 2.6

Flow {
    id: root
    property var theme: null
    property var options: []
    property string selectedValue: ""
    signal selected(string val)

    spacing: 8

    Repeater {
        model: root.options
        delegate: Rectangle {
            height: 36
            width: Math.max(72, lbl.implicitWidth + 24)
            radius: 18
            color: (root.selectedValue === modelData)
                   ? (root.theme ? root.theme.accentColor : "#2E9BFF")
                   : Qt.rgba(1, 1, 1, 0.08)
            border.color: (root.selectedValue === modelData)
                          ? (root.theme ? root.theme.accentColor : "#2E9BFF")
                          : (root.theme ? root.theme.borderColor : "#2D476B")
            border.width: 1

            Text {
                id: lbl
                anchors.centerIn: parent
                text: modelData
                color: (root.selectedValue === modelData) ? "#08121E" : (root.theme ? root.theme.textPrimary : "#FFFFFF")
                font.pixelSize: 13
                font.bold: root.selectedValue === modelData
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { root.selected(modelData); }
            }
        }
    }
}
