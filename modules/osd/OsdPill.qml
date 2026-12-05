import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../components"
import "../../services"
import "../../theme"

// Aquarium OSD: icon, quiet label, value and a water-level bar. No inner box.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property bool hasBar: Osd.kind === "volume" || Osd.kind === "brightness"
    readonly property int pillHeight: root.hasBar ? 52 : 36
    readonly property string kindLabel: {
        switch (Osd.kind) {
        case "volume": return "громкость";
        case "brightness": return "яркость";
        case "mic": return "микрофон";
        case "caps": return "капс";
        case "layout": return "раскладка";
        case "caffeine": return "кафеин";
        default: return "состояние";
        }
    }
    readonly property string iconName: {
        switch (Osd.kind) {
        case "volume": return "volume";
        case "brightness": return "sun";
        case "mic": return "mic";
        case "caps": return "layout";
        case "layout": return "layout";
        case "caffeine": return "coffee";
        default: return "bubble";
        }
    }
    readonly property color accent: {
        if (Osd.kind === "volume" && Osd.label === "mute")
            return Theme.alert;
        if (Osd.kind === "mic" && Osd.label === "mic off")
            return Theme.alert;
        if (Osd.kind === "caps")
            return Osd.label === "капс вкл" ? Theme.signal : Theme.muted;
        if (Osd.kind === "layout")
            return Theme.clockColor;
        if (Osd.kind === "caffeine")
            return Osd.value >= 0.5 ? Theme.signal : Theme.muted;
        return Theme.accent;
    }
    readonly property string displayValue: {
        if (root.hasBar)
            return Math.round(Math.max(0, Math.min(1, Osd.value)) * 100) + "%";
        return Osd.label;
    }

    screen: root.modelData
    visible: Osd.shown && Osd.screen === root.modelData.name

    anchors.bottom: true
    margins.bottom: Theme.barHeight + Theme.s2
    implicitWidth: 240
    implicitHeight: root.pillHeight + 8
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:mew-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region { item: pill }

    Item {
        id: pill

        x: 4
        y: 4
        width: 232
        height: root.pillHeight

        PixelPanel {
            anchors.fill: parent
            notch: Theme.notch
            borderWidth: Theme.border
            fillColor: Theme.plate
            borderColor: root.accent
            showShadow: true
            shadowColor: Theme.shadow
            shadowOffset: Theme.border
        }

        PixelIcon {
            id: icon

            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.verticalCenter: parent.verticalCenter
            name: root.iconName
            color: root.accent
            accent: Theme.muted
            pixelSize: 2
        }

        Column {
            id: body

            anchors.left: icon.right
            anchors.leftMargin: Theme.s3
            anchors.right: parent.right
            anchors.rightMargin: Theme.s3
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s1

            Item {
                width: parent.width
                height: 14

                PixelText {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.kindLabel
                    pixelSize: Theme.micro
                    color: Theme.muted
                }

                PixelText {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.displayValue
                    family: Theme.monoFont
                    pixelSize: Theme.body
                    bold: true
                    color: root.hasBar ? Theme.text : root.accent
                }
            }

            Item {
                width: parent.width
                height: 6
                visible: root.hasBar

                Rectangle {
                    anchors.fill: parent
                    color: Theme.canvas
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.round(parent.width * Math.max(0, Math.min(1, Osd.value)) / 2) * 2
                    color: root.accent
                }
            }
        }

        Connections {
            target: Osd

            function onShownChanged(): void {
                if (Osd.shown)
                    rise.restart();
            }
        }

        SequentialAnimation {
            id: rise

            PropertyAction { target: pill; property: "y"; value: 8 }
            PauseAnimation { duration: 45 }
            PropertyAction { target: pill; property: "y"; value: 4 }
        }
    }
}
