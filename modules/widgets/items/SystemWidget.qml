import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// System monitor in the postcard style: the CPU load is the big pixel number
// over the sky, the plate underneath lists memory, disk, battery and uptime.
Item {
    id: root

    readonly property color panelFill: Theme.widgetPlate
    readonly property int plateHeight: 138

    component MetricRow: Item {
        id: row

        property string label: ""
        property string value: ""
        property real fraction: 0
        property color color: Theme.accent

        implicitHeight: 22

        PixelText {
            anchors.left: parent.left
            anchors.top: parent.top
            text: row.label
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
        }

        PixelText {
            anchors.right: parent.right
            anchors.top: parent.top
            text: row.value
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.text
            horizontalAlignment: Text.AlignRight
        }

        MeterBar {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 5
            value: row.fraction
            color: row.color
        }
    }

    function percent(value: real): string {
        return Math.round(Math.max(0, Math.min(1, value)) * 100) + "%";
    }

    function gb(value: real): string {
        return value.toFixed(1);
    }

    function uptimeText(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        if (h > 0)
            return "аптайм " + h + " ч " + m + " мин";
        return "аптайм " + m + " мин";
    }

    Item {
        id: stage

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: plate.top

        WidgetBackdrop {
            anchors.fill: parent
            horizon: 0.74
            flat: 0.66
            ridge: 0.40
            fadeFrom: 0.76
            fadeColor: root.panelFill
        }

        PixelText {
            id: title

            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: "система"
            family: Theme.uiFont
            pixelSize: Theme.clock
            color: Theme.text
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
        }


        PixelText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.percent(SystemStats.cpu)
            smoothText: true
            family: Theme.displayFont
            pixelSize: 40
            color: Theme.clockColor
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
        }
    }

    Rectangle {
        id: plate

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.plateHeight
        color: root.panelFill
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.s3
        anchors.rightMargin: Theme.s3
        anchors.bottomMargin: Theme.s3
        height: root.plateHeight - Theme.s3

        PixelText {
            id: uptime

            anchors.left: parent.left
            anchors.top: parent.top
            text: root.uptimeText(SystemStats.uptime)
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.8)
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: uptime.bottom
            anchors.topMargin: Theme.s2
            spacing: Theme.s1

            MetricRow {
                width: parent.width
                label: "ЦП"
                value: root.percent(SystemStats.cpu)
                fraction: SystemStats.cpu
                color: Theme.alert
            }

            MetricRow {
                width: parent.width
                label: "ОЗУ"
                value: root.gb(SystemStats.ramUsedGb) + "/" + root.gb(SystemStats.ramTotalGb) + " гб"
                fraction: SystemStats.ram
                color: Theme.accent
            }

            MetricRow {
                width: parent.width
                label: "ДИСК"
                value: root.gb(SystemStats.diskUsedGb) + "/" + root.gb(SystemStats.diskTotalGb) + " гб"
                fraction: SystemStats.disk
                color: Theme.p.mint
            }

            MetricRow {
                width: parent.width
                label: "БАТ"
                value: Battery.present
                    ? Math.round(Battery.percent) + "%" + (Battery.charging ? " ↑" : "")
                    : "—"
                fraction: Battery.present ? Battery.percent / 100 : 0
                color: Theme.signal
            }
        }
    }
}
