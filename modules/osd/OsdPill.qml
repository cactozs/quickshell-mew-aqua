import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../components"
import "../../services"
import "../../theme"

// Aquarium-shaped OSD: an icon, a small label, a water-level bar and the
// value. It rises in three hard steps and disappears after 1.3 s.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property bool hasBar: Osd.kind === "volume" || Osd.kind === "brightness"
    readonly property int pillHeight: root.hasBar ? 56 : 40
    readonly property string kindLabel: {
        switch (Osd.kind) {
        case "volume": return "громкость";
        case "brightness": return "яркость";
        case "mic": return "микрофон";
        case "caps": return "капс";
        case "layout": return "раскладка";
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
        default: return "bubble";
        }
    }
    readonly property color accent: {
        if (Osd.kind === "volume" && Osd.label === "mute")
            return Theme.p.coral;
        if (Osd.kind === "mic" && Osd.label === "mic off")
            return Theme.p.coral;
        if (Osd.kind === "caps")
            return Osd.label === "CAPS ON" ? Theme.p.lemon : Theme.p.muted;
        if (Osd.kind === "layout")
            return Theme.p.lilac;
        return Theme.p.aqua;
    }
    readonly property string displayValue: {
        if (root.hasBar)
            return Math.round(Math.max(0, Math.min(1, Osd.value)) * 100) + "%";
        return Osd.label;
    }

    screen: root.modelData
    visible: Osd.shown && Osd.screen === root.modelData.name

    anchors.bottom: true
    margins.bottom: Theme.barHeight + 10
    implicitWidth: 264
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
        width: 256
        height: root.pillHeight

        PixelPanel {
            anchors.fill: parent
            notch: 4
            borderWidth: 2
            padding: 0
            fillColor: Theme.p.surface
            borderColor: root.accent
            highlightColor: Qt.lighter(Theme.p.surface, 1.2)
            shadeColor: Qt.darker(Theme.p.surface, 1.25)
            shadowColor: Theme.p.shadow
            shadowOpacity: 0.6
            shadowOffsetX: 2
            shadowOffsetY: 2
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 12
            spacing: 10

            PixelPanel {
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                notch: 4
                borderWidth: 2
                padding: 0
                showShadow: false
                showHighlight: false
                fillColor: Theme.p.deepest
                borderColor: root.accent

                PixelIcon {
                    anchors.centerIn: parent
                    name: root.iconName
                    color: root.accent
                    accent: Theme.cool
                    pixelSize: 2
                }
            }

            Column {
                width: parent.width - 38
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Item {
                    width: parent.width
                    height: 12

                    PixelText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.kindLabel
                        pixelSize: 10
                        color: Theme.p.muted
                    }

                    PixelText {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.displayValue
                        family: Theme.monoFont
                        pixelSize: root.hasBar ? 10 : 12
                        bold: true
                        color: root.hasBar ? Theme.p.text : root.accent
                    }
                }

                Item {
                    width: parent.width
                    height: 16
                    visible: root.hasBar

                    PixelPanel {
                        anchors.fill: parent
                        notch: 2
                        borderWidth: 2
                        padding: 0
                        showShadow: false
                        showHighlight: false
                        fillColor: Theme.p.deepest
                        borderColor: Theme.p.outline
                    }

                    Item {
                        anchors.fill: parent
                        anchors.margins: 2
                        clip: true

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: Math.round((parent.width * Math.max(0, Math.min(1, Osd.value))) / 2) * 2
                            height: 8
                            color: root.accent

                            Rectangle {
                                anchors.top: parent.top
                                width: parent.width
                                height: 2
                                color: Theme.p.mint
                            }
                        }

                        Rectangle {
                            x: Math.round(parent.width * 0.25)
                            y: 4
                            width: 2
                            height: 2
                            color: Theme.p.mint
                            opacity: 0.55
                        }

                        Rectangle {
                            x: Math.round(parent.width * 0.68)
                            y: 6
                            width: 2
                            height: 2
                            color: Theme.p.mint
                            opacity: 0.4
                        }
                    }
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

            PropertyAction {
                target: pill
                property: "y"
                value: root.hasBar ? 12 : 8
            }
            PauseAnimation { duration: 45 }
            PropertyAction {
                target: pill
                property: "y"
                value: root.hasBar ? 8 : 6
            }
            PauseAnimation { duration: 45 }
            PropertyAction { target: pill; property: "y"; value: 4 }
        }
    }
}
