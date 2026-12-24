import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Status readouts: bare icons and numbers, hover gives a fill and a hint.
// Every icon that stands for something the user can change is also a button:
// network and bluetooth open their settings page, caffeine turns itself off.
Row {
    id: root

    // Narrow screens keep the icons and drop the numbers that need an extra
    // glance to read.
    property bool compact: false

    spacing: Theme.s3

    // ---- status icons --------------------------------------------------------

    BarStatusButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: Caffeine.enabled
        glyph: "coffee"
        tint: Theme.signal
        shade: Theme.signal
        hint: "кафеин держит сессию — клик выключит"
        onClicked: Caffeine.enabled = false
    }

    BarStatusButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: BluetoothState.available && BluetoothState.enabled
        glyph: "bluetooth"
        tint: BluetoothState.connected ? Theme.accent : Theme.muted
        shade: BluetoothState.connected ? Theme.accent : Theme.muted
        hint: BluetoothState.connected
            ? "bluetooth: подключено — открыть настройки"
            : "bluetooth включён, ни к чему не подключён — открыть настройки"
        onClicked: Panels.openSettings(Compositor.focusedOutput, "bluetooth")
    }

    BarStatusButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Network.online ? "wifi" : "wifiOff"
        tint: Network.online ? Theme.accent : Theme.disabled
        shade: Network.online ? Theme.accent : Theme.disabled
        hint: Network.online
            ? (Network.connectedName !== ""
                ? "сеть: " + Network.connectedName + " — открыть настройки"
                : "сеть есть — открыть настройки")
            : "сети нет — открыть настройки"
        onClicked: Panels.openSettings(Compositor.focusedOutput, "network")
    }

    // ---- volume --------------------------------------------------------------

    Item {
        id: volume

        anchors.verticalCenter: parent.verticalCenter
        width: Theme.control
        height: Theme.control

        property bool hovered: false

        Rectangle {
            anchors.fill: parent
            color: volume.hovered ? Theme.raised : "transparent"

            Behavior on color {
                enabled: Theme.motion
                ColorAnimation { duration: Theme.animFast }
            }
        }

        PixelIcon {
            anchors.centerIn: parent
            name: Audio.effectiveMuted ? "volumeOff" : "volume"
            color: Audio.effectiveMuted ? Theme.disabled : Theme.text
            accent: Audio.effectiveMuted ? Theme.disabled : Theme.accent
            pixelSize: 2
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                volume.hovered = true;
                Hint.show("звук " + Audio.percent + "% · клик — выключить, колесо — громкость",
                    volume);
            }
            onExited: {
                volume.hovered = false;
                Hint.hide();
            }
            onClicked: Audio.toggleMute()
            onWheel: wheel => {
                Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05));
            }
        }
    }

    // ---- battery -------------------------------------------------------------

    Item {
        id: battery

        anchors.verticalCenter: parent.verticalCenter
        visible: Battery.present
        implicitWidth: batteryRow.implicitWidth
        implicitHeight: Theme.control

        property bool hovered: false

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -Theme.s1
            anchors.rightMargin: -Theme.s1
            color: battery.hovered ? Theme.raised : "transparent"

            Behavior on color {
                enabled: Theme.motion
                ColorAnimation { duration: Theme.animFast }
            }
        }

        Row {
            id: batteryRow

            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s1

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: Battery.plugged ? "bolt" : "battery"
                color: Battery.plugged ? Theme.accent
                    : Battery.percent < 0.2 ? Theme.alert
                    : Theme.muted
                accent: Battery.plugged ? Theme.accent : Theme.muted
                pixelSize: 2
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(Battery.percent * 100) + "%"
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.text
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                visible: Battery.statusShort !== ""
                text: Battery.statusShort
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.muted
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                battery.hovered = true;
                Hint.show(Battery.plugged
                    ? "заряжается · " + Math.round(Battery.percent * 100) + "% — открыть питание"
                    : "батарея " + Math.round(Battery.percent * 100) + "% — открыть питание",
                    battery);
            }
            onExited: {
                battery.hovered = false;
                Hint.hide();
            }
            onClicked: Panels.openSettings(Compositor.focusedOutput, "power")
        }
    }

    // ---- cpu / ram -----------------------------------------------------------

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.s2
        visible: SystemStats.ready && !root.compact

        MiniMeter {
            anchors.verticalCenter: parent.verticalCenter
            value: SystemStats.cpu
            color: Theme.accent
            icon: "cpu"
        }

        MiniMeter {
            anchors.verticalCenter: parent.verticalCenter
            value: SystemStats.ram
            color: Theme.cool
            icon: "ram"
        }
    }

    // ---- keyboard layout -----------------------------------------------------

    PixelText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Compositor.currentLayout !== "" && !root.compact
        text: Compositor.currentLayout
        family: Theme.monoFont
        pixelSize: Theme.micro
        color: Theme.muted
    }
}

